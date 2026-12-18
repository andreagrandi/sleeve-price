import Foundation

/// Sends authenticated requests to the Discogs API and maps failures to DiscogsError.
public actor DiscogsClient {
    private static let baseURL = URL(string: "https://api.discogs.com")!

    private let credentials: DiscogsCredentials
    private let session: URLSession

    public init(credentials: DiscogsCredentials, session: URLSession = .shared) {
        self.credentials = credentials
        self.session = session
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
        let request = try makeRequest(path: path, query: query)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            throw Self.map(error)
        } catch {
            throw .unreadableResponse
        }

        guard let http = response as? HTTPURLResponse else { throw .unreadableResponse }
        switch http.statusCode {
        case 200...299: return data
        case 404: throw .notFound
        case 429: throw .rateLimited
        default: throw .server(status: http.statusCode)
        }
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
        request.setValue(
            "Discogs key=\(credentials.key), secret=\(credentials.secret)",
            forHTTPHeaderField: "Authorization"
        )
        request.setValue(
            "SleevePrice/\(SleevePriceKit.version) +https://github.com/andreagrandi/sleeve-price",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue("application/vnd.discogs.v2.discogs+json", forHTTPHeaderField: "Accept")
        return request
    }

    /// Network reachability and timeout problems all read as offline to the user.
    private static func map(_ error: URLError) -> DiscogsError {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed,
             .timedOut, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed:
            return .offline
        default:
            return .unreadableResponse
        }
    }
}
