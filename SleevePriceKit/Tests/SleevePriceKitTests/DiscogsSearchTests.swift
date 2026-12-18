import Foundation
import Testing
@testable import SleevePriceKit

private func searchClient(body: String = #"{"results": []}"#) -> DiscogsClient {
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

private func sentRawQuery() throws -> String {
    let url = try #require(StubURLProtocol.seenRequests.last?.url)
    return try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.percentEncodedQuery)
}

// Extends DiscogsClientTests to share its serialized suite and the stub's static state.
extension DiscogsClientTests {
    @Test func wordsSearchSendsQAndMasterType() async throws {
        _ = try await searchClient().search(.words(["the", "beatles", "let", "it", "be"]))

        #expect(try sentQuery() == [
            "q": "the beatles let it be", "type": "master", "format": "Vinyl", "per_page": "25"
        ])
        #expect(StubURLProtocol.seenRequests.last?.url?.path == "/database/search")
    }

    @Test func artistTitleSearchSendsArtistAndReleaseTitle() async throws {
        _ = try await searchClient().search(.artistTitle(artist: "The Beatles", title: "Let It Be"))

        #expect(try sentQuery() == [
            "artist": "The Beatles", "release_title": "Let It Be",
            "type": "master", "format": "Vinyl", "per_page": "25"
        ])
    }

    @Test func artistTitleSearchOmitsMissingParts() async throws {
        _ = try await searchClient().search(.artistTitle(artist: nil, title: "Let It Be"))

        #expect(try sentQuery() == [
            "release_title": "Let It Be", "type": "master", "format": "Vinyl", "per_page": "25"
        ])
    }

    @Test func barcodeSearchSendsBarcodeAndReleaseType() async throws {
        _ = try await searchClient().search(.barcode("602438310364"))

        #expect(try sentQuery() == [
            "barcode": "602438310364", "type": "release", "format": "Vinyl", "per_page": "25"
        ])
    }

    @Test func catalogueNumberSearchSendsCatnoAndReleaseType() async throws {
        _ = try await searchClient().search(.catalogueNumber("PCS 7096"))

        #expect(try sentQuery() == [
            "catno": "PCS 7096", "type": "release", "format": "Vinyl", "per_page": "25"
        ])
    }

    @Test func accentsAndAmpersandsArePercentEncoded() async throws {
        _ = try await searchClient().search(.words(["Sigur Rós", "Ágætis byrjun"]))
        let raw = try sentRawQuery()

        #expect(raw.contains("q=Sigur%20R%C3%B3s%20%C3%81g%C3%A6tis%20byrjun"))
        #expect(try sentQuery()["q"] == "Sigur Rós Ágætis byrjun")

        _ = try await searchClient().search(.words(["Simon & Garfunkel"]))
        #expect(try sentRawQuery().contains("q=Simon%20%26%20Garfunkel"))
        #expect(try sentQuery()["q"] == "Simon & Garfunkel")
    }

    @Test func plusSignIsPercentEncoded() async throws {
        _ = try await searchClient().search(.catalogueNumber("A+B"))

        #expect(try sentRawQuery().contains("catno=A%2BB"))
        #expect(try sentQuery()["catno"] == "A+B")
    }

    @Test func recordedMasterSearchDecodesSplitArtistAndTitle() async throws {
        try await withFixtureClient { client in
            let results = try await client.search(.words(["the beatles let it be"]))

            #expect(results.count == 25)
            let first = try #require(results.first)
            #expect(first.id == 24212)
            #expect(first.type == "master")
            #expect(first.masterID == 24212)
            #expect(first.artist == "The Beatles")
            #expect(first.title == "Let It Be")
            #expect(first.year == 1970)
            #expect(first.coverURL?.host == "i.discogs.com")
            #expect(first.thumbURL?.host == "i.discogs.com")
            #expect(first.formats == ["Vinyl", "LP", "Album", "Stereo"])
            #expect(first.labels == ["Apple Records", "Garrod & Lofthouse", "Northern Songs", "Harrisongs"])
            #expect(first.catalogueNumber == "PCS 7096")
            #expect(first.country == "UK")
        }
    }

    @Test func recordedArtistTitleSearchDecodes() async throws {
        try await withFixtureClient { client in
            let results = try await client.search(.artistTitle(artist: "The Beatles", title: "Let It Be"))

            #expect(results.first?.artist == "The Beatles")
            #expect(results.first?.title == "Let It Be")
        }
    }

    @Test func recordedBarcodeSearchDecodesReleaseWithMasterID() async throws {
        try await withFixtureClient { client in
            let results = try await client.search(.barcode("602438310364"))

            #expect(results.count == 1)
            #expect(results.first?.id == 20801179)
            #expect(results.first?.type == "release")
            #expect(results.first?.masterID == 24212)
            #expect(results.first?.year == 2021)
        }
    }

    @Test func recordedEmptySearchReturnsNoResults() async throws {
        try await withFixtureClient { client in
            let results = try await client.search(.words(["zzqx no such record xq"]))

            #expect(results.isEmpty)
        }
    }

    @Test func releaseWithoutMasterDecodesWithNilMasterID() async throws {
        let body = #"""
        {"results": [
            {"id": 1, "type": "release", "master_id": 0, "title": "A - B", "year": "1999"},
            {"id": 2, "type": "release", "title": "C - D", "year": "1999"}
        ]}
        """#
        let results = try await searchClient(body: body).search(.barcode("1"))

        #expect(results.map(\.masterID) == [nil, nil])
        #expect(results.map(\.id) == [1, 2])
    }

    @Test func emptyOrZeroYearDecodesToNil() async throws {
        let body = #"""
        {"results": [
            {"id": 1, "type": "release", "title": "A - B", "year": ""},
            {"id": 2, "type": "release", "title": "A - B", "year": "0"},
            {"id": 3, "type": "release", "title": "A - B"}
        ]}
        """#
        let results = try await searchClient(body: body).search(.barcode("1"))

        #expect(results.map(\.year) == [nil, nil, nil])
    }

    @Test func titleSplitsOnFirstSeparatorAndStripsDisambiguation() async throws {
        let body = #"""
        {"results": [
            {"id": 1, "type": "master", "title": "Nirvana (2) - Nevermind - Live"},
            {"id": 2, "type": "master", "title": "Untitled"}
        ]}
        """#
        let results = try await searchClient(body: body).search(.words(["x"]))

        #expect(results[0].artist == "Nirvana")
        #expect(results[0].title == "Nevermind - Live")
        #expect(results[1].artist == nil)
        #expect(results[1].title == "Untitled")
    }

    @Test func removingDisambiguationOnlyStripsTrailingNumber() {
        #expect(ArtistName.removingDisambiguation("Nirvana (2)") == "Nirvana")
        #expect(ArtistName.removingDisambiguation("Nirvana") == "Nirvana")
        #expect(ArtistName.removingDisambiguation("(500) Days (2)") == "(500) Days")
        #expect(ArtistName.removingDisambiguation("Blink (182)x") == "Blink (182)x")
    }
}
