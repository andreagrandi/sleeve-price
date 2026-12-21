import Foundation
import Testing
@testable import SleevePriceKit

private func mastersClient(body: String) -> DiscogsClient {
    StubURLProtocol.install { request in
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        return (response, Data(body.utf8))
    }
    return DiscogsClient(
        credentials: DiscogsCredentials(key: "key", secret: "secret"),
        session: StubURLProtocol.session()
    )
}

private func sentQuery() throws -> [String: String] {
    let url = try #require(StubURLProtocol.seenRequests.last?.url)
    let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
    return Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
}

// Extends DiscogsClientTests to share its serialized suite and the stub's static state.
extension DiscogsClientTests {
    @Test func recordedMasterDecodesHeaderDetails() async throws {
        try await withFixtureClient { client in
            let master = try await client.master(id: 24212)

            #expect(master.id == 24212)
            #expect(master.artist == "The Beatles")
            #expect(master.title == "Let It Be")
            #expect(master.year == 1970)
            #expect(master.mainReleaseID == 5787944)
            #expect(master.coverURL?.absoluteString.hasPrefix("https://i.discogs.com/bQdMQbKkjypufFFF5VJ9") == true)
        }
    }

    /// The app fills the result header from the search hit instead of requesting the master.
    @Test(arguments: [(24212, "The Beatles", "Let It Be"), (900_000_001, "The Velvet Hours", "Low Tide Radio")])
    func masterSearchHitHasTheMastersHeaderDetails(id: Int, artist: String, title: String) async throws {
        try await withFixtureClient { client in
            let master = try await client.master(id: id)
            let queries: [SearchQuery] = [
                .artistTitle(artist: artist, title: title),
                .words(artist.lowercased().split(separator: " ").map(String.init)
                    + title.lowercased().split(separator: " ").map(String.init))
            ]
            for query in queries {
                let results = try await client.search(query)
                let hit = try #require(results.first { $0.id == id })
                #expect(hit.artist == master.artist)
                #expect(hit.title == master.title)
                #expect(hit.year == master.year)
                #expect(hit.coverURL != nil)
                #expect(hit.coverURL == master.coverURL)
            }
        }
    }

    @Test func masterStripsDisambiguationAndIgnoresZeroYear() async throws {
        let body = #"""
        {"id": 1, "title": "T", "year": 0, "main_release": 0,
         "artists": [{"name": "Nirvana (2)"}],
         "images": [{"type": "secondary", "uri": "https://example.com/a.jpg"}]}
        """#
        let master = try await mastersClient(body: body).master(id: 1)

        #expect(master.artist == "Nirvana")
        #expect(master.year == nil)
        #expect(master.mainReleaseID == nil)
        #expect(master.coverURL == nil)
    }

    @Test func versionsRequestSendsVinylSortAndPageOnly() async throws {
        let client = mastersClient(body: #"{"versions": []}"#)
        _ = try await client.versions(masterID: 24212)

        #expect(StubURLProtocol.seenRequests.last?.url?.path == "/masters/24212/versions")
        #expect(try sentQuery() == [
            "format": "Vinyl", "sort": "released", "sort_order": "asc", "per_page": "50", "page": "1"
        ])
    }

    @Test func versionsRequestAddsCountryAndReleasedWhenSet() async throws {
        let client = mastersClient(body: #"{"versions": []}"#)

        _ = try await client.versions(masterID: 1, filters: PressingFilters(country: "UK"), page: 3)
        #expect(try sentQuery() == [
            "format": "Vinyl", "sort": "released", "sort_order": "asc", "per_page": "50",
            "page": "3", "country": "UK"
        ])

        _ = try await client.versions(masterID: 1, filters: PressingFilters(year: 1970))
        #expect(try sentQuery()["released"] == "1970")
        #expect(try sentQuery()["country"] == nil)
    }

    @Test func versionsRequestSendsCountryAndYearTogetherAndIgnoresForSaleOnly() async throws {
        let client = mastersClient(body: #"{"versions": []}"#)
        _ = try await client.versions(
            masterID: 1, filters: PressingFilters(country: "Italy", year: 1970, forSaleOnly: true)
        )
        #expect(try sentQuery() == [
            "format": "Vinyl", "sort": "released", "sort_order": "asc", "per_page": "50",
            "page": "1", "country": "Italy", "released": "1970"
        ])
    }

    @Test func recordedVersionsDecodePressings() async throws {
        try await withFixtureClient { client in
            let page = try await client.versions(masterID: 24212)

            #expect(page.pressings.count == 50)
            let first = try #require(page.pressings.first)
            #expect(first.releaseID == 377554)
            #expect(first.title == "Let It Be")
            #expect(first.country == "US")
            #expect(first.year == 1970)
            #expect(first.label == "Apple Records")
            #expect(first.catalogueNumber == "AR 34001")
            #expect(first.formatDescription == "LP, Album, Stereo")
            #expect(first.thumbURL != nil)
        }
    }

    @Test func recordedVersionsDecodeAvailableFilters() async throws {
        try await withFixtureClient { client in
            let page = try await client.versions(masterID: 24212)

            #expect(page.availableCountries.prefix(3) == ["US", "UK", "Japan"])
            #expect(page.availableCountries.count == 53)
            #expect(page.availableYears.first == 1970)
            #expect(page.availableYears.last == 2024)
            #expect(page.availableYears == page.availableYears.sorted())
        }
    }

    @Test func recordedPressingWithoutCountryDecodesWithNilCountry() async throws {
        try await withFixtureClient { client in
            let page = try await client.versions(masterID: 24212)
            let pressing = try #require(page.pressings.first { $0.releaseID == 6622798 })

            #expect(pressing.country == nil)
            #expect(pressing.year == 1970)
        }
    }

    @Test func pressingKeepsOnlyYearAndToleratesMissingValues() async throws {
        let body = #"""
        {"versions": [
            {"id": 1, "title": "A", "released": "1970-03-06", "country": "UK", "format": "LP"},
            {"id": 2, "title": "B", "released": "", "country": "", "format": "LP"},
            {"id": 3, "title": "C"}
        ]}
        """#
        let page = try await mastersClient(body: body).versions(masterID: 1)

        #expect(page.pressings.map(\.year) == [1970, nil, nil])
        #expect(page.pressings.map(\.country) == ["UK", nil, nil])
        #expect(page.pressings.map(\.releaseID) == [1, 2, 3])
        #expect(page.nextPage == nil)
        #expect(page.availableCountries.isEmpty)
        #expect(page.availableYears.isEmpty)
    }

    @Test func nextPageComesFromPaginationAndHitsPageTwoFixture() async throws {
        try await withFixtureClient { client in
            let first = try await client.versions(masterID: 24212)
            let nextPage = try #require(first.nextPage)
            #expect(nextPage == 2)

            let second = try await client.versions(masterID: 24212, page: nextPage)
            #expect(!second.pressings.isEmpty)
            #expect(second.nextPage == 3)

            let urls = StubURLProtocol.seenRequests.compactMap { $0.url?.absoluteString }
            #expect(urls.count == 2)
            #expect(urls[1] == "https://api.discogs.com/masters/24212/versions?format=Vinyl&sort=released&sort_order=asc&per_page=50&page=2")
        }
    }

    @Test func lastPageHasNoNextPage() async throws {
        let body = #"""
        {"pagination": {"page": 8, "pages": 8, "urls": {"prev": "https://api.discogs.com/masters/1/versions?page=7"}},
         "versions": []}
        """#
        let page = try await mastersClient(body: body).versions(masterID: 1, page: 8)

        #expect(page.nextPage == nil)
    }
}
