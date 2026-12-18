#if DEBUG
import Foundation
import os
import SleevePriceKit

/// Answers api.discogs.com requests from the recorded fixtures bundled in Debug builds.
/// An unmatched request is logged and fails, so it never reaches the network.
final class FixtureURLProtocol: URLProtocol, @unchecked Sendable {
    private static let logger = Logger(subsystem: "com.andreagrandi.SleevePrice", category: "DiscogsFixtures")

    private static var directory: URL? {
        Bundle.main.resourceURL?.appendingPathComponent("DiscogsFixtures.bundle")
    }

    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FixtureURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        do {
            guard let directory = Self.directory, let fixture = try DiscogsFixture.load(for: url, in: directory) else {
                let message = "No Discogs fixture for \(url.absoluteString), expected \(DiscogsFixture.fileName(for: url))"
                Self.logger.error("\(message, privacy: .public)")
                client?.urlProtocol(self, didFailWithError: URLError(.fileDoesNotExist, userInfo: [
                    NSURLErrorFailingURLErrorKey: url,
                    NSLocalizedDescriptionKey: message
                ]))
                return
            }
            client?.urlProtocol(self, didReceive: fixture.response(for: url), cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: fixture.body)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
#endif
