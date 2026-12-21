import Foundation

/// Sends authenticated requests to the Discogs API and maps failures to DiscogsError.
/// Requests are signed as the signed-in user, or carry only the app's consumer key for a guest.
public actor DiscogsClient {
    private static let baseURL = URL(string: "https://api.discogs.com")!

    static let userAgent = "SleevePrice/\(SleevePriceKit.version) +https://github.com/andreagrandi/sleeve-price"

    /// Access tokens Discogs refused, such as after the user revoked the app on discogs.com.
    public nonisolated let rejectedTokens: AsyncStream<OAuthToken>
    private let rejections: AsyncStream<OAuthToken>.Continuation

    private let credentials: DiscogsCredentials
    private var userToken: OAuthToken?
    private let session: URLSession
    private let sleep: @Sendable (Duration) async throws -> Void
    private let limiter: RateLimiter
    private let cache = ResponseCache()

    /// Waits before each retry of a 429. After the last one the call throws rateLimited.
    // One retry only: the limit is a moving 60 second window that all guests share, so more retries mostly add load.
    private static let retryDelays: [Duration] = [.seconds(2)]

    public init(
        credentials: DiscogsCredentials,
        userToken: OAuthToken? = nil,
        session: URLSession = .shared,
        sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) {
        self.credentials = credentials
        self.session = session
        self.sleep = sleep
        self.limiter = RateLimiter(sleep: sleep)
        self.userToken = userToken
        (rejectedTokens, rejections) = AsyncStream.makeStream()
    }

    /// Signs later requests as this user, or as a guest when nil.
    public func setUserToken(_ token: OAuthToken?) async {
        guard token != userToken else { return }
        userToken = token
        // The user and the guests have separate limits, so the last reported allowance no longer applies.
        await limiter.resetAllowance()
    }

    /// Fetches a path and decodes the JSON body into the requested type.
    public func get<T: Decodable & Sendable>(
        _ path: String,
        query: [URLQueryItem] = [],
        as type: T.Type = T.self
    ) async throws(DiscogsError) -> T {
        let body = try await data(for: path, query: query)
        do {
            return try JSONDecoder().decode(T.self, from: body)
        } catch {
            throw .unreadableResponse
        }
    }

    /// Fetches a path and returns the raw body of a successful response.
    public func data(for path: String, query: [URLQueryItem] = []) async throws(DiscogsError) -> Data {
        guard !credentials.isEmpty else { throw .missingCredentials }
        var request = try makeRequest(path: path, query: query)
        let key = request.url?.absoluteString ?? path

        if Task.isCancelled { throw .cancelled }
        if let cached = await cache.data(for: key) { return cached }

        var retries = 0
        var rejected: OAuthToken?
        while true {
            let token = rejected == nil ? userToken : nil
            request.setValue(authorization(for: token), forHTTPHeaderField: "Authorization")
            let (data, http) = try await send(request)
            switch http.statusCode {
            case 200...299:
                await cache.store(data, for: key)
                // The guest request worked, so the token was the problem and not the app's key.
                if let rejected { await forget(rejected) }
                return data
            case 401 where token != nil:
                rejected = token
            case 404:
                throw .notFound
            case 429:
                guard retries < Self.retryDelays.count else { throw .rateLimited }
                do {
                    try await sleep(Self.retryDelays[retries])
                } catch {
                    throw .cancelled
                }
                retries += 1
            default:
                throw .server(status: http.statusCode)
            }
        }
    }

    /// Goes back to guest requests, unless the user signed in again in the meantime.
    private func forget(_ token: OAuthToken) async {
        guard userToken == token else { return }
        rejections.yield(token)
        await setUserToken(nil)
    }

    private func authorization(for token: OAuthToken?) -> String {
        guard let token else { return "Discogs key=\(credentials.key), secret=\(credentials.secret)" }
        return OAuthHeader.value(credentials: credentials, token: token)
    }

    /// Sends one request inside a limiter slot and frees the slot on every path.
    private func send(_ request: URLRequest) async throws(DiscogsError) -> (Data, HTTPURLResponse) {
        do {
            try await limiter.acquire()
        } catch {
            throw .cancelled
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            await limiter.release()
            if error is CancellationError { throw .cancelled }
            if let urlError = error as? URLError { throw Self.map(urlError) }
            throw .unreadableResponse
        }
        await limiter.release()

        guard let http = response as? HTTPURLResponse else { throw .unreadableResponse }
        await limiter.record(
            limit: http.value(forHTTPHeaderField: "X-Discogs-Ratelimit").flatMap { Int($0) },
            remaining: http.value(forHTTPHeaderField: "X-Discogs-Ratelimit-Remaining").flatMap { Int($0) }
        )
        return (data, http)
    }

    private func makeRequest(path: String, query: [URLQueryItem]) throws(DiscogsError) -> URLRequest {
        var components = URLComponents(
            url: Self.baseURL.appendingPathComponent(path),
            resolvingAgainstBaseURL: false
        )
        if !query.isEmpty {
            components?.queryItems = query
            // URLComponents leaves "+" alone, but Discogs reads it as a space.
            let encoded = components?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
            components?.percentEncodedQuery = encoded
        }
        guard let url = components?.url else { throw .unreadableResponse }

        var request = URLRequest(url: url)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.discogs.v2.discogs+json", forHTTPHeaderField: "Accept")
        return request
    }

    /// Network reachability and timeout problems all read as offline to the user.
    static func map(_ error: URLError) -> DiscogsError {
        switch error.code {
        case .cancelled:
            return .cancelled
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed,
             .timedOut, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed:
            return .offline
        default:
            return .unreadableResponse
        }
    }
}
