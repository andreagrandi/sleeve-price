import Foundation
import SleevePriceKit
import Testing
@testable import SleevePrice

struct PickAlbumModelTests {
    private func result(
        id: Int, type: String = "master", masterID: Int? = nil, artist: String? = "The Beatles",
        year: Int? = 1970, formats: [String] = ["Vinyl", "LP", "Album"]
    ) -> SearchResult {
        SearchResult(
            id: id, type: type, masterID: masterID, artist: artist, title: "Let It Be",
            year: year, thumbURL: URL(string: "https://example.com/a.jpg"), coverURL: nil,
            formats: formats, labels: [], catalogueNumber: nil, country: nil
        )
    }

    @Test func countLineUsesPluralForSeveralMatches() {
        let model = PickAlbumModel(results: [result(id: 1), result(id: 2), result(id: 3)])
        #expect(model.countLine == "3 matches found on Discogs. Tap a release to check prices.")
    }

    @Test func countLineUsesSingularForOneMatch() {
        let model = PickAlbumModel(results: [result(id: 1)])
        #expect(model.countLine == "1 match found on Discogs. Tap a release to check prices.")
    }

    @Test func rowShowsTitleSubtitleCaptionAndThumbnail() {
        let row = PickAlbumModel(results: [result(id: 1)]).rows[0]
        #expect(row.title == "Let It Be")
        #expect(row.subtitle == "The Beatles · 1970")
        #expect(row.caption == "LP, Album")
        #expect(row.thumbURL == URL(string: "https://example.com/a.jpg"))
    }

    @Test func captionIsNilWhenVinylIsTheOnlyFormat() {
        #expect(PickAlbumModel(results: [result(id: 1, formats: ["Vinyl"])]).rows[0].caption == nil)
    }

    @Test func subtitleDropsAMissingPart() {
        #expect(PickAlbumModel(results: [result(id: 1, year: nil)]).rows[0].subtitle == "The Beatles")
        #expect(PickAlbumModel(results: [result(id: 1, artist: nil)]).rows[0].subtitle == "1970")
        #expect(PickAlbumModel(results: [result(id: 1, artist: nil, year: nil)]).rows[0].subtitle == "")
    }

    @Test func captionIsNilWithoutFormats() {
        #expect(PickAlbumModel(results: [result(id: 1, formats: [])]).rows[0].caption == nil)
    }

    @Test func masterRowSelectsItsMaster() {
        let row = PickAlbumModel(results: [result(id: 24212)]).rows[0]
        #expect(row.selection == AlbumSelection(masterID: 24212, releaseID: nil))
    }

    @Test func releaseRowSelectsItsMasterAndThePressing() {
        let row = PickAlbumModel(results: [result(id: 99, type: "release", masterID: 24212)]).rows[0]
        #expect(row.selection == AlbumSelection(masterID: 24212, releaseID: 99))
    }

    @Test func releaseWithoutMasterHasNilMaster() {
        let row = PickAlbumModel(results: [result(id: 99, type: "release", masterID: nil)]).rows[0]
        #expect(row.selection == AlbumSelection(masterID: nil, releaseID: 99))
    }
}
