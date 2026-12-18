import SleevePriceKit
import Testing
@testable import SleevePrice

@MainActor
struct SearchByTextModelTests {
    private func result(id: Int, type: String = "master", masterID: Int? = nil) -> SearchResult {
        SearchResult(
            id: id, type: type, masterID: masterID, artist: "The Beatles", title: "Let It Be",
            year: 1970, thumbURL: nil, coverURL: nil, formats: [], labels: [], catalogueNumber: nil, country: nil
        )
    }

    private func model(returning results: [SearchResult] = []) -> SearchByTextModel {
        SearchByTextModel(search: { _ in results })
    }

    @Test func canSearchIsFalseWhenAllFieldsAreBlank() {
        let model = model()
        model.artist = "  "
        #expect(!model.canSearch)
    }

    @Test(arguments: ["artist", "title", "code"])
    func canSearchIsTrueWhenAnyOneFieldHasText(field: String) {
        let model = model()
        switch field {
        case "artist": model.artist = "Pink Floyd"
        case "title": model.title = "Animals"
        default: model.code = "PCS 7096"
        }
        #expect(model.canSearch)
    }

    @Test func artistAndTitleBuildAnArtistTitleQuery() {
        let model = model()
        model.artist = " The Beatles "
        model.title = "Let It Be"
        #expect(model.query == .artistTitle(artist: "The Beatles", title: "Let It Be"))
    }

    @Test func blankFieldBecomesNilInTheQuery() {
        let model = model()
        model.artist = "The Beatles"
        model.title = "  "
        #expect(model.query == .artistTitle(artist: "The Beatles", title: nil))
    }

    @Test func codeWinsOverArtistAndTitle() {
        let model = model()
        model.artist = "The Beatles"
        model.code = "602438310364"
        #expect(model.query == .barcode("602438310364"))
    }

    @Test func textSearchWithOneMasterRoutesStraightToTheResult() async {
        let model = model(returning: [result(id: 24212)])
        model.artist = "The Beatles"
        let outcome = await model.submit()
        #expect(outcome == .result(AlbumSelection(masterID: 24212, releaseID: nil)))
    }

    @Test func textSearchWithSeveralMastersRoutesToPickAlbum() async {
        let results = [result(id: 1), result(id: 2)]
        let model = model(returning: results)
        model.artist = "The Beatles"
        let outcome = await model.submit()
        #expect(outcome == .pickAlbum(results))
    }

    @Test func noResultsShowsAMessageAndDoesNotRoute() async {
        let model = model(returning: [])
        model.artist = "Nobody"
        let outcome = await model.submit()
        #expect(outcome == nil)
        #expect(model.message != nil)
    }

    @Test func codeSearchWithOneReleaseOpensItsMasterWithThePressing() async {
        let model = model(returning: [result(id: 99, type: "release", masterID: 24212)])
        model.code = "602438310364"
        let outcome = await model.submit()
        #expect(outcome == .result(AlbumSelection(masterID: 24212, releaseID: 99)))
    }

    @Test func codeSearchWithSeveralReleasesRoutesToDistinctMasters() {
        let first = result(id: 1, type: "release", masterID: 10)
        let duplicate = result(id: 2, type: "release", masterID: 10)
        let other = result(id: 3, type: "release", masterID: 20)
        let noMaster = result(id: 4, type: "release", masterID: nil)
        let outcome = SearchByTextModel.route(
            results: [first, duplicate, other, noMaster],
            for: .catalogueNumber("PCS 7096")
        )
        #expect(outcome == .pickAlbum([first, other, noMaster]))
    }

    @Test func discogsErrorShowsAMessage() async {
        let model = SearchByTextModel(search: { _ throws(DiscogsError) in throw .offline })
        model.artist = "The Beatles"
        let outcome = await model.submit()
        #expect(outcome == nil)
        #expect(model.message != nil)
        #expect(!model.isSearching)
    }
}
