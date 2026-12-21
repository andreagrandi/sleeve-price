import Foundation

/// Signs a user in to Discogs with OAuth 1.0a: request token, approval on discogs.com, access token, username.
public struct DiscogsSignIn: Sendable {
    /// Shows the page and returns the callback URL, or nil when the user closes the page.
    public typealias Authorize = @MainActor (URL) async throws -> URL?

    public static let callbackScheme = "sleeveprice"
    static let callback = "\(callbackScheme)://oauth"

    private static let apiURL = URL(string: "https://api.discogs.com/oauth")!
    private static let authorizeURL = URL(string: "https://www.discogs.com/oauth/authorize")!

    private struct Identity: Decodable {
        let username: String
    }

    private let credentials: DiscogsCredentials
    private let session: URLSession

    public init(credentials: DiscogsCredentials, session: URLSession = .shared) {
        self.credentials = credentials
        self.session = session
    }

    /// Runs the whole flow. Returns nil when the user closes the page or declines.
    @MainActor
    public func run(authorize: Authorize) async throws(DiscogsError) -> DiscogsAccount? {
        guard !credentials.isEmpty else { throw .missingCredentials }
        let requestToken = try await token(
            from: "request_token", method: "GET", signedWith: nil, extra: [("oauth_callback", Self.callback)]
        )

        let page = Self.authorizeURL.appending(queryItems: [URLQueryItem(name: "oauth_token", value: requestToken.token)])
        let callbackURL: URL?
        do {
            callbackURL = try await authorize(page)
        } catch {
            throw .unreadableResponse
        }
        guard let callbackURL else { return nil }
        guard let verifier = try Self.verifier(from: callbackURL, requestToken: requestToken) else { return nil }

        let accessToken = try await token(
            from: "access_token", method: "POST", signedWith: requestToken, extra: [("oauth_verifier", verifier)]
        )
        return DiscogsAccount(username: try await username(for: accessToken), accessToken: accessToken)
    }

    /// Reads the verifier from the callback. Returns nil when the user declined.
    static func verifier(from callback: URL, requestToken: OAuthToken) throws(DiscogsError) -> String? {
        let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> String? { items.first { $0.name == name }?.value }

        if value("denied") != nil { return nil }
        // A callback for another request token does not belong to this sign-in.
        guard value("oauth_token") == requestToken.token, let verifier = value("oauth_verifier"), !verifier.isEmpty else {
            throw .unreadableResponse
        }
        return verifier
    }

    private func token(
        from endpoint: String,
        method: String,
        signedWith token: OAuthToken?,
        extra: [(String, String)]
    ) async throws(DiscogsError) -> OAuthToken {
        let body = try await send(endpoint, method: method, token: token, extra: extra)
        var form = URLComponents()
        form.percentEncodedQuery = String(decoding: body, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        let items = form.queryItems ?? []
        guard
            let token = items.first(where: { $0.name == "oauth_token" })?.value, !token.isEmpty,
            let secret = items.first(where: { $0.name == "oauth_token_secret" })?.value, !secret.isEmpty
        else { throw .unreadableResponse }
        return OAuthToken(token: token, secret: secret)
    }

    private func username(for token: OAuthToken) async throws(DiscogsError) -> String {
        let body = try await send("identity", method: "GET", token: token)
        do {
            return try JSONDecoder().decode(Identity.self, from: body).username
        } catch {
            throw .unreadableResponse
        }
    }

    private func send(
        _ endpoint: String,
        method: String,
        token: OAuthToken?,
        extra: [(String, String)] = []
    ) async throws(DiscogsError) -> Data {
        var request = URLRequest(url: Self.apiURL.appendingPathComponent(endpoint))
        request.httpMethod = method
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue(DiscogsClient.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(
            OAuthHeader.value(credentials: credentials, token: token, extra: extra),
            forHTTPHeaderField: "Authorization"
        )

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            if error is CancellationError { throw .cancelled }
            if let urlError = error as? URLError { throw DiscogsClient.map(urlError) }
            throw .unreadableResponse
        }
        guard let http = response as? HTTPURLResponse else { throw .unreadableResponse }
        switch http.statusCode {
        case 200...299: return data
        case 429: throw .rateLimited
        default: throw .server(status: http.statusCode)
        }
    }
}

