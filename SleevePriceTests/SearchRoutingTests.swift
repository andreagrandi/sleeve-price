import SleevePriceKit
import Testing
@testable import SleevePrice

struct SearchRoutingTests {
    private func result(id: Int, type: String = "master", masterID: Int? = nil) -> SearchResult {
        SearchResult(
            id: id, type: type, masterID: masterID, artist: "The Beatles", title: "Let It Be",
            year: 1970, thumbURL: nil, coverURL: nil, formats: [], labels: [], catalogueNumber: nil, country: nil
        )
    }

    private let textQuery = SearchQuery.artistTitle(artist: "The Beatles", title: "Let It Be")

    @Test func noResultsRoutesToNoResults() {
        #expect(SearchRouting.route(results: [], for: textQuery) == .noResults)
        #expect(SearchRouting.route(results: [], for: .barcode("602438310364")) == .noResults)
    }

    @Test func exactlyOneMasterRoutesStraightToTheResult() {
        let outcome = SearchRouting.route(results: [result(id: 24212)], for: textQuery)
        #expect(outcome == .result(AlbumSelection(masterID: 24212, releaseID: nil)))
    }

    @Test func severalMastersRouteToPickAlbum() {
        let results = [result(id: 1), result(id: 2)]
        #expect(SearchRouting.route(results: results, for: textQuery) == .pickAlbum(results))
    }

    @Test func oneReleaseFromACodeOpensItsMasterWithThePressing() {
        let outcome = SearchRouting.route(
            results: [result(id: 99, type: "release", masterID: 24212)],
            for: .barcode("602438310364")
        )
        #expect(outcome == .result(AlbumSelection(masterID: 24212, releaseID: 99)))
    }

    @Test func oneReleaseWithoutAMasterKeepsANilMaster() {
        let outcome = SearchRouting.route(
            results: [result(id: 99, type: "release", masterID: nil)],
            for: .catalogueNumber("PCS 7096")
        )
        #expect(outcome == .result(AlbumSelection(masterID: nil, releaseID: 99)))
    }

    @Test func severalReleasesFromACodeRouteToDistinctMasters() {
        let first = result(id: 1, type: "release", masterID: 10)
        let duplicate = result(id: 2, type: "release", masterID: 10)
        let other = result(id: 3, type: "release", masterID: 20)
        let noMaster = result(id: 4, type: "release", masterID: nil)
        let outcome = SearchRouting.route(
            results: [first, duplicate, other, noMaster],
            for: .catalogueNumber("PCS 7096")
        )
        #expect(outcome == .pickAlbum([first, other, noMaster]))
    }
}
