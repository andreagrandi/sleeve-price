#if DEBUG
import Foundation
import os
import SleevePriceKit

/// Answers api.discogs.com requests from the recorded fixtures bundled in Debug builds.
/// An unmatched request is logged and fails, so it never reaches the network.
///
/// A launch mode changes the answers:
/// - `.offline` fails each distinct URL with `notConnectedToInternet` the first time and answers from the fixtures after that, so "Try again" repeats the request.
/// - `.rateLimited` answers every request with an empty HTTP 429.
final class FixtureURLProtocol: URLProtocol, @unchecked Sendable {
    private static let logger = Logger(subsystem: "com.andreagrandi.SleevePrice", category: "DiscogsFixtures")

    enum Mode {
        case normal
        case offline
        case rateLimited

        /// Reads -DiscogsOffline or -DiscogsRateLimited from the launch arguments.
        init(arguments: [String]) {
            if arguments.contains("-DiscogsOffline") {
                self = .offline
            } else if arguments.contains("-DiscogsRateLimited") {
                self = .rateLimited
            } else {
                self = .normal
            }
        }
    }

    nonisolated(unsafe) static var mode = Mode.normal
    private static let seenURLs = OSAllocatedUnfairLock(initialState: Set<URL>())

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
        switch Self.mode {
        case .normal:
            break
        case .offline:
            let isFirstRequest = Self.seenURLs.withLock { $0.insert(url).inserted }
            if isFirstRequest {
                client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
                return
            }
        case .rateLimited:
            let response = HTTPURLResponse(
                url: url, statusCode: 429, httpVersion: nil, headerFields: ["content-type": "application/json"]
            )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data("{}".utf8))
            client?.urlProtocolDidFinishLoading(self)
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
