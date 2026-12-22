#if DEBUG
import Foundation

/// Answers guest searches with a 429 and lets everything else reach the real Discogs.
/// Launch with -LimitDiscogsGuests to try signing in from the rate limit message.
final class GuestLimitURLProtocol: URLProtocol, @unchecked Sendable {
    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.protocolClasses = [GuestLimitURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    /// Guests send the app's key as "Discogs key=...". Signed-in and sign-in requests use OAuth.
    override class func canInit(with request: URLRequest) -> Bool {
        request.url?.host == "api.discogs.com"
            && request.value(forHTTPHeaderField: "Authorization")?.hasPrefix("Discogs key=") == true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url,
              let response = HTTPURLResponse(url: url, statusCode: 429, httpVersion: nil, headerFields: nil) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data("{}".utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
#endif
