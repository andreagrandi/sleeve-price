import Foundation
import Testing
@testable import SleevePriceKit

private struct SearchPage: Decodable, Sendable {
    struct Pagination: Decodable, Sendable { let items: Int }
    struct Result: Decodable, Sendable {
        let id: Int
        let title: String
    }
    let pagination: Pagination
    let results: [Result]
}

private let fixtureDirectory = Bundle.module.resourceURL!.appendingPathComponent("Fixtures/Discogs")

private let masterSearchQuery = [
    URLQueryItem(name: "q", value: "the beatles let it be"),
    URLQueryItem(name: "type", value: "master"),
    URLQueryItem(name: "format", value: "Vinyl"),
    URLQueryItem(name: "per_page", value: "25")
]

/// Runs a body against a client backed by the fixtures, then reports every unmatched URL as an issue.
private func withFixtureClient(
    _ body: (DiscogsClient) async throws -> Void
) async rethrows {
    StubURLProtocol.installFixtures()
    let client = DiscogsClient(
        credentials: DiscogsCredentials(key: "fixtures", secret: "fixtures"),
        session: StubURLProtocol.session()
    )
    do {
        try await body(client)
    } catch {
        reportUnmatchedFixtures()
        throw error
    }
    reportUnmatchedFixtures()
}

private func reportUnmatchedFixtures() {
    for url in StubURLProtocol.unmatchedFixtureURLs {
        Issue.record("No Discogs fixture for \(url.absoluteString), expected \(DiscogsFixture.fileName(for: url))")
    }
}

private func fixtureFile(named name: String) throws -> [String: Any] {
    let data = try Data(contentsOf: fixtureDirectory.appendingPathComponent(name))
    return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
}

// These tests extend DiscogsClientTests so they share its serialized suite and the stub's static state.
// Move both to a parent serialized suite if more suites start using StubURLProtocol.
extension DiscogsClientTests {
    @Test func masterSearchDecodesRecordedResponse() async throws {
        try await withFixtureClient { client in
            let page = try await client.get("/database/search", query: masterSearchQuery, as: SearchPage.self)

            #expect(page.pagination.items > 0)
            #expect(page.results.first?.id == 24212)
            #expect(page.results.first?.title == "The Beatles - Let It Be")
        }
    }

    @Test func emptySearchDecodesToNoResults() async throws {
        try await withFixtureClient { client in
            let query = [
                URLQueryItem(name: "q", value: "zzqx no such record xq"),
                URLQueryItem(name: "type", value: "master"),
                URLQueryItem(name: "format", value: "Vinyl"),
                URLQueryItem(name: "per_page", value: "25")
            ]
            let page = try await client.get("/database/search", query: query, as: SearchPage.self)

            #expect(page.results.isEmpty)
            #expect(page.pagination.items == 0)
        }
    }

    @Test func rateLimitedFixtureThrowsRateLimited() async {
        await withFixtureClient { client in
            do {
                _ = try await client.data(
                    for: "/marketplace/stats/4790817",
                    query: [URLQueryItem(name: "curr_abbr", value: "EUR")]
                )
                Issue.record("Expected a rate limit error")
            } catch {
                #expect((error as? DiscogsError) == .rateLimited)
            }
        }
    }

    @Test func requestWithoutFixtureReportsFullURL() async {
        let missingURL = "https://api.discogs.com/masters/999999999"
        await withKnownIssue {
            await withFixtureClient { client in
                _ = try? await client.data(for: "/masters/999999999")
            }
        } matching: { issue in
            issue.comments.contains { $0.rawValue == "No Discogs fixture for \(missingURL), expected masters-999999999.json" }
        }
        #expect(StubURLProtocol.seenRequests.map { $0.url?.absoluteString } == [missingURL])
        #expect(StubURLProtocol.unmatchedFixtureURLs.map(\.absoluteString) == [missingURL])
    }

    @Test func fileNameMatchesRecordedMasterSearch() throws {
        let url = try #require(URL(string: "https://api.discogs.com/database/search?q=the%20beatles%20let%20it%20be&type=master&format=Vinyl&per_page=25"))
        #expect(
            DiscogsFixture.fileName(for: url)
                == "database-search_format-vinyl_per-page-25_q-the-beatles-let-it-be_type-master.json"
        )
    }

    @Test func fileNameForNextPageURLMatchesPageTwoFixture() throws {
        let page1 = try fixtureFile(named: "masters-24212-versions_format-vinyl_page-1_per-page-50_sort-released_sort-order-asc.json")
        let body = try #require(page1["body"] as? [String: Any])
        let pagination = try #require(body["pagination"] as? [String: Any])
        let urls = try #require(pagination["urls"] as? [String: String])
        let nextString = try #require(urls["next"])
        let next = try #require(URL(string: nextString))

        #expect(
            DiscogsFixture.fileName(for: next)
                == "masters-24212-versions_format-vinyl_page-2_per-page-50_sort-released_sort-order-asc.json"
        )
    }

    @Test func fileNameMatchesRecordedStats() throws {
        let url = try #require(URL(string: "https://api.discogs.com/marketplace/stats/377554?curr_abbr=EUR"))
        #expect(DiscogsFixture.fileName(for: url) == "marketplace-stats-377554_curr-abbr-eur.json")
    }

    @Test func everyFixtureFileIsReachableByItsRequest() throws {
        let names = try FileManager.default.contentsOfDirectory(atPath: fixtureDirectory.path)
            .filter { $0.hasSuffix(".json") }
        #expect(names.count >= 15)

        for name in names {
            let root = try fixtureFile(named: name)
            let request = try #require(root["request"] as? [String: Any])
            var components = URLComponents(string: "https://api.discogs.com")!
            components.path = try #require(request["path"] as? String)
            let query = request["query"] as? [String: String] ?? [:]
            if !query.isEmpty {
                components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
            }
            let url = try #require(components.url)

            #expect(DiscogsFixture.fileName(for: url) == name)
            #expect(try DiscogsFixture.load(for: url, in: fixtureDirectory) != nil)
        }
    }
}
