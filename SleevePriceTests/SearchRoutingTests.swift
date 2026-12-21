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
        let album = result(id: 24212)
        let outcome = SearchRouting.route(results: [album], for: textQuery)
        #expect(outcome == .result(.master(id: 24212, album: album)))
    }

    @Test func severalMastersRouteToPickAlbum() {
        let results = [result(id: 1), result(id: 2)]
        #expect(SearchRouting.route(results: results, for: textQuery) == .pickAlbum(results, code: nil))
    }

    @Test func oneReleaseFromACodeOpensItsMasterWithThePressing() {
        let release = result(id: 99, type: "release", masterID: 24212)
        let outcome = SearchRouting.route(results: [release], for: .barcode("602438310364"))
        #expect(outcome == .result(.scannedRelease(release: release, code: .barcode("602438310364"))))
    }

    @Test func oneReleaseWithoutAMasterKeepsANilMaster() {
        let release = result(id: 99, type: "release", masterID: nil)
        let outcome = SearchRouting.route(results: [release], for: .catalogueNumber("PCS 7096"))
        #expect(outcome == .result(.scannedRelease(release: release, code: .catalogueNumber("PCS 7096"))))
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
        #expect(outcome == .pickAlbum([first, other, noMaster], code: .catalogueNumber("PCS 7096")))
    }
}
