import Foundation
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

    private func freshStore() -> RecentSearchesStore {
        let name = "SearchByTextModelTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return RecentSearchesStore(defaults: defaults)
    }

    private func model(returning results: [SearchResult] = []) -> SearchByTextModel {
        SearchByTextModel(recents: freshStore(), search: { _ in results })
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
        let album = result(id: 24212)
        let model = model(returning: [album])
        model.artist = "The Beatles"
        let outcome = await model.submit()
        #expect(outcome == .result(.master(id: 24212, album: album)))
    }

    @Test func textSearchWithSeveralMastersRoutesToPickAlbum() async {
        let results = [result(id: 1), result(id: 2)]
        let model = model(returning: results)
        model.artist = "The Beatles"
        let outcome = await model.submit()
        #expect(outcome == .pickAlbum(results, code: nil))
    }

    @Test func noResultsShowsTheNoResultsStatusAndDoesNotRoute() async {
        let model = model(returning: [])
        model.artist = "Nobody"
        let outcome = await model.submit()
        #expect(outcome == nil)
        #expect(model.status == .noResults)
    }

    @Test func codeSearchWithOneReleaseOpensItsMasterWithThePressing() async {
        let release = result(id: 99, type: "release", masterID: 24212)
        let model = model(returning: [release])
        model.code = "602438310364"
        let outcome = await model.submit()
        #expect(outcome == .result(.scannedRelease(release: release, code: .barcode("602438310364"))))
    }

    @Test func discogsErrorShowsAMessage() async {
        let model = SearchByTextModel(recents: freshStore(), search: { _ throws(DiscogsError) in throw .offline })
        model.artist = "The Beatles"
        let outcome = await model.submit()
        #expect(outcome == nil)
        #expect(model.status == .content(for: .offline))
        #expect(!model.isSearching)
    }

    @Test func editSearchClearsTheStatusAndKeepsTheFields() async {
        let model = model(returning: [])
        model.artist = "Nobody"
        _ = await model.submit()
        model.editSearch()
        #expect(model.status == nil)
        #expect(model.artist == "Nobody")
    }

    @Test func retryRepeatsTheFailedQueryWithoutRecordingItAgain() async {
        let failing = FailureSwitch()
        let store = freshStore()
        let found = result(id: 24212)
        let model = SearchByTextModel(recents: store, search: { _ throws(DiscogsError) in
            if failing.isOn { throw .offline }
            return [found]
        })
        model.artist = "The Beatles"
        _ = await model.submit()
        #expect(model.status == .content(for: .offline))
        failing.isOn = false
        let outcome = await model.retry()
        #expect(outcome == .result(.master(id: 24212, album: found)))
        #expect(model.status == nil)
        #expect(store.searches.count == 1)
    }

    @Test func rateLimitKeepsRetryClosedForAMinute() async {
        let clock = TestClock()
        let calls = CallCounter()
        let model = SearchByTextModel(recents: freshStore(), search: { _ throws(DiscogsError) in
            calls.count += 1
            throw .rateLimited
        }, now: { clock.date })
        model.artist = "The Beatles"
        _ = await model.submit()
        #expect(!model.canRetry)
        clock.advance(by: 59)
        #expect(!model.canRetry)
        _ = await model.retry()
        #expect(calls.count == 1)
        clock.advance(by: 1)
        #expect(model.canRetry)
        _ = await model.retry()
        #expect(calls.count == 2)
    }

    @Test func submitRecordsTheTypedSearch() async {
        let store = freshStore()
        let model = SearchByTextModel(recents: store, search: { _ in [] })
        model.artist = " The Beatles "
        model.title = "Let It Be"
        _ = await model.submit()
        #expect(store.searches.count == 1)
        #expect(store.searches[0].artist == "The Beatles")
        #expect(store.searches[0].title == "Let It Be")
        #expect(store.searches[0].code == nil)
    }

    @Test func codeSearchRecordsOnlyTheCode() async {
        let store = freshStore()
        let model = SearchByTextModel(recents: store, search: { _ in [] })
        model.artist = "The Beatles"
        model.code = "PCS 7096"
        _ = await model.submit()
        #expect(store.searches.map(\.rowText) == ["PCS 7096"])
        #expect(store.searches[0].artist == nil)
    }

    @Test func blockedSubmitRecordsNothing() async {
        let store = freshStore()
        let model = SearchByTextModel(recents: store, search: { _ in [] })
        model.artist = "   "
        _ = await model.submit()
        #expect(store.searches.isEmpty)
    }

    @Test func applyFillsFieldsAndClearsTheOthers() {
        let model = model()
        model.code = "PCS 7096"
        model.apply(RecentSearch(artist: "The Beatles", title: nil, code: nil, date: .now))
        #expect(model.artist == "The Beatles")
        #expect(model.title == "")
        #expect(model.code == "")
    }

    private func rateLimitedModel(
        clock: TestClock, limited: FailureSwitch, calls: CallCounter
    ) -> SearchByTextModel {
        let model = SearchByTextModel(
            recents: freshStore(),
            search: { _ throws(DiscogsError) in
                calls.count += 1
                if limited.isOn { throw .rateLimited }
                return []
            },
            now: { clock.date }
        )
        model.artist = "The Beatles"
        return model
    }

    @Test func signingInAfterARateLimitRepeatsTheSearch() async {
        let limited = FailureSwitch()
        let calls = CallCounter()
        let model = rateLimitedModel(clock: TestClock(), limited: limited, calls: calls)
        _ = await model.submit()
        #expect(!model.canRetry)
        limited.isOn = false

        _ = await model.retry(afterSignIn: signInAttempt(returning: testAccount))

        #expect(calls.count == 2)
        #expect(model.canRetry)
        #expect(model.status == .noResults)
    }

    @Test func cancellingSignInKeepsTheMessageAndTheWait() async {
        let clock = TestClock()
        let calls = CallCounter()
        let model = rateLimitedModel(clock: clock, limited: FailureSwitch(), calls: calls)
        _ = await model.submit()

        _ = await model.retry(afterSignIn: signInAttempt(returning: nil))

        #expect(model.status == .content(for: .rateLimited))
        #expect(!model.canRetry)
        #expect(calls.count == 1)
        clock.advance(by: 60)
        #expect(model.canRetry)
    }

    #if DEBUG
    @Test func pastedLetItBeFixtureGivesTheWordsItsCleanupTestExpects() {
        #expect(SearchByTextModel.pastedWords(from: "LET ITBE") == ["LET ITBE"])
    }

    @Test func pastedTextDropsNoiseAndKeepsReadingOrder() {
        let text = "@ PARLOPHONE\nTHE BEATLES\n\nLET IT BE\nPCS 7096\nSTEREO\n"
        #expect(SearchByTextModel.pastedWords(from: text) == ["PARLOPHONE", "THE BEATLES", "LET IT BE"])
    }

    @Test func pastedBlankTextGivesNoWords() {
        #expect(SearchByTextModel.pastedWords(from: " \n\n").isEmpty)
    }
    #endif
}
