import Foundation
import Testing
@testable import SleevePriceKit

/// Answers requests from a closure and counts them. Tests share it, so they run serialized.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    typealias Handler = @Sendable (URLRequest) throws -> (HTTPURLResponse, Data)

    private static let lock = NSLock()
    nonisolated(unsafe) private static var handler: Handler?
    nonisolated(unsafe) private static var requests: [URLRequest] = []
    nonisolated(unsafe) private static var missingFixtureURLs: [URL] = []

    static func install(_ newHandler: @escaping Handler) {
        lock.lock()
        defer { lock.unlock() }
        handler = newHandler
        requests = []
        missingFixtureURLs = []
    }

    /// Answers from the recorded fixtures and fails any request without one.
    static func installFixtures() {
        let directory = Bundle.module.resourceURL!.appendingPathComponent("Fixtures/Discogs")
        install { request in
            let url = request.url!
            guard let fixture = try DiscogsFixture.load(for: url, in: directory) else {
                recordMissingFixture(url)
                let message = "No Discogs fixture for \(url.absoluteString), expected \(DiscogsFixture.fileName(for: url))"
                throw URLError(.fileDoesNotExist, userInfo: [
                    NSURLErrorFailingURLErrorKey: url,
                    NSLocalizedDescriptionKey: message
                ])
            }
            return (fixture.response(for: url), fixture.body)
        }
    }

    private static func recordMissingFixture(_ url: URL) {
        lock.lock()
        defer { lock.unlock() }
        missingFixtureURLs.append(url)
    }

    static var unmatchedFixtureURLs: [URL] {
        lock.lock()
        defer { lock.unlock() }
        return missingFixtureURLs
    }

    static var seenRequests: [URLRequest] {
        lock.lock()
        defer { lock.unlock() }
        return requests
    }

    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lock.lock()
        Self.requests.append(request)
        let current = Self.handler
        Self.lock.unlock()

        guard let current else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
            return
        }
        do {
            let (response, data) = try current(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

private struct Item: Decodable, Sendable, Equatable {
    let id: Int
}

private func respond(status: Int, body: String = "{}") -> StubURLProtocol.Handler {
    { request in
        let response = HTTPURLResponse(
            url: request.url!,
            statusCode: status,
            httpVersion: nil,
            headerFields: nil
        )!
        return (response, Data(body.utf8))
    }
}

private func makeClient(key: String = "key123", secret: String = "secret456") -> DiscogsClient {
    DiscogsClient(
        credentials: DiscogsCredentials(key: key, secret: secret),
        session: StubURLProtocol.session(),
        sleep: { _ in }
    )
}

private func fetchError(_ client: DiscogsClient) async -> DiscogsError? {
    do {
        _ = try await client.get("/database/search", as: Item.self)
        return nil
    } catch {
        return error
    }
}

@Suite(.serialized)
struct DiscogsClientTests {
    @Test func requestCarriesAuthorizationAndUserAgent() async throws {
        StubURLProtocol.install(respond(status: 200, body: "{\"id\": 1}"))
        let client = makeClient()

        _ = try await client.get("/releases/1", query: [URLQueryItem(name: "q", value: "a")], as: Item.self)

        let request = try #require(StubURLProtocol.seenRequests.first)
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Discogs key=key123, secret=secret456")
        #expect(
            request.value(forHTTPHeaderField: "User-Agent")
                == "SleevePrice/\(SleevePriceKit.version) +https://github.com/andreagrandi/sleeve-price"
        )
        #expect(request.url?.absoluteString == "https://api.discogs.com/releases/1?q=a")
    }

    @Test func successfulResponseDecodes() async throws {
        StubURLProtocol.install(respond(status: 200, body: "{\"id\": 42}"))

        let item = try await makeClient().get("/releases/42", as: Item.self)

        #expect(item == Item(id: 42))
    }

    @Test func lostConnectionMapsToOffline() async {
        StubURLProtocol.install { _ in throw URLError(.networkConnectionLost) }
        #expect(await fetchError(makeClient()) == .offline)
    }

    @Test func noInternetMapsToOffline() async {
        StubURLProtocol.install { _ in throw URLError(.notConnectedToInternet) }
        #expect(await fetchError(makeClient()) == .offline)
    }

    @Test func status429MapsToRateLimited() async {
        StubURLProtocol.install(respond(status: 429))
        #expect(await fetchError(makeClient()) == .rateLimited)
    }

    @Test func status404MapsToNotFound() async {
        StubURLProtocol.install(respond(status: 404))
        #expect(await fetchError(makeClient()) == .notFound)
    }

    @Test func serverStatusesMapToServerError() async {
        StubURLProtocol.install(respond(status: 500))
        #expect(await fetchError(makeClient()) == .server(status: 500))
        StubURLProtocol.install(respond(status: 503))
        #expect(await fetchError(makeClient()) == .server(status: 503))
    }

    @Test func otherClientErrorMapsToServerError() async {
        StubURLProtocol.install(respond(status: 401))
        #expect(await fetchError(makeClient()) == .server(status: 401))
    }

    @Test func invalidJSONMapsToUnreadableResponse() async {
        StubURLProtocol.install(respond(status: 200, body: "not json"))
        #expect(await fetchError(makeClient()) == .unreadableResponse)
    }

    @Test func emptyCredentialsFailWithoutSendingRequest() async {
        StubURLProtocol.install(respond(status: 200, body: "{\"id\": 1}"))

        let error = await fetchError(makeClient(key: "", secret: ""))

        #expect(error == .missingCredentials)
        #expect(StubURLProtocol.seenRequests.isEmpty)
    }
}
