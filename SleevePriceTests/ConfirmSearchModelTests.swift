import Testing
@testable import SleevePriceKit
@testable import SleevePrice

@MainActor
struct ConfirmSearchModelTests {
    private static func result(id: Int) -> SearchResult {
        SearchResult(
            id: id, type: "master", masterID: nil, artist: "The Beatles", title: "Let It Be \(id)",
            year: 1970, thumbURL: nil, coverURL: nil, formats: ["Vinyl"], labels: [], catalogueNumber: nil, country: nil
        )
    }

    private func makeModel(
        words: [String] = ["The Beatles", "Let It Be"],
        barcode: String? = nil,
        results: [SearchResult] = [],
        search: ConfirmSearchModel.Search? = nil
    ) -> ConfirmSearchModel {
        ConfirmSearchModel(
            input: ConfirmSearchInput(words: words, barcode: barcode, photo: nil),
            search: search ?? { _ in results }
        )
    }

    @Test func removedChipIsLeftOutOfTheQuery() {
        let model = makeModel(words: ["The Beatles", "Let It Be", "Apple"])
        model.removeChip(at: 2)
        #expect(model.query == .words(["The Beatles", "Let It Be"]))
    }

    @Test func chipsAreSentAsQWithMasterTypeAndVinylFormat() {
        let model = makeModel()
        let items = model.query?.queryItems
        #expect(items?.first { $0.name == "q" }?.value == "The Beatles Let It Be")
        #expect(items?.first { $0.name == "type" }?.value == "master")
        #expect(items?.first { $0.name == "format" }?.value == "Vinyl")
    }

    @Test func badgeShowsOnlyWhenABarcodeWasRead() {
        #expect(makeModel(barcode: nil).barcodeBadgeTitle == nil)
        #expect(makeModel(barcode: "0602537867136").barcodeBadgeTitle == "Barcode found · 0602537867136")
    }

    @Test func refinementAddsOneChipPerCommaSeparatedPart() {
        let model = makeModel(words: [])
        model.addRefinement("  Abbey Road , Beatles,, ")
        #expect(model.chips == ["Abbey Road", "Beatles"])
        model.addRefinement("   ")
        #expect(model.chips == ["Abbey Road", "Beatles"])
    }

    @Test func editingAChipReplacesItsText() {
        let model = makeModel()
        model.commitEdit(at: 1, text: " Abbey Road ")
        #expect(model.chips == ["The Beatles", "Abbey Road"])
    }

    @Test func emptyEditRemovesTheChip() {
        let model = makeModel()
        model.commitEdit(at: 0, text: "   ")
        #expect(model.chips == ["Let It Be"])
    }

    @Test func cannotSearchWithoutChips() async {
        let model = makeModel(words: ["Beatles"])
        #expect(model.canSearch)
        model.removeChip(at: 0)
        #expect(!model.canSearch)
        #expect(await model.submit() == nil)
    }

    @Test func oneResultGoesStraightToTheResult() async {
        let album = Self.result(id: 7)
        let model = makeModel(results: [album])
        #expect(await model.submit() == .result(.master(id: 7, album: album)))
    }

    @Test func severalResultsGoToPickAlbum() async {
        let results = [Self.result(id: 1), Self.result(id: 2)]
        let model = makeModel(results: results)
        #expect(await model.submit() == .pickAlbum(results, code: nil))
    }

    @Test func noResultsShowTheNoResultsStatus() async {
        let model = makeModel(results: [])
        #expect(await model.submit() == nil)
        #expect(model.status == .noResults)
    }

    @Test func editSearchClearsTheStatusAndKeepsTheChips() async {
        let model = makeModel(results: [])
        _ = await model.submit()
        model.editSearch()
        #expect(model.status == nil)
        #expect(model.chips == ["The Beatles", "Let It Be"])
    }

    @Test func searchErrorShowsTheOfflineStatus() async {
        let model = makeModel(search: { _ throws(DiscogsError) in throw .offline })
        #expect(await model.submit() == nil)
        #expect(model.status == .content(for: .offline))
    }

    @Test func retryRepeatsTheQuery() async {
        let failing = FailureSwitch()
        let found = Self.result(id: 7)
        let model = makeModel(search: { _ throws(DiscogsError) in
            if failing.isOn { throw .offline }
            return [found]
        })
        _ = await model.submit()
        failing.isOn = false
        #expect(await model.retry() == .result(.master(id: 7, album: found)))
        #expect(model.status == nil)
    }

    @Test func rateLimitKeepsRetryClosedForAMinute() async {
        let clock = TestClock()
        let calls = CallCounter()
        let model = ConfirmSearchModel(
            input: ConfirmSearchInput(words: ["Beatles"], barcode: nil, photo: nil),
            search: { _ throws(DiscogsError) in
                calls.count += 1
                throw .rateLimited
            },
            now: { clock.date }
        )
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

    private func rateLimitedModel(
        clock: TestClock, limited: FailureSwitch, calls: CallCounter
    ) -> ConfirmSearchModel {
        ConfirmSearchModel(
            input: ConfirmSearchInput(words: ["Beatles"], barcode: nil, photo: nil),
            search: { _ throws(DiscogsError) in
                calls.count += 1
                if limited.isOn { throw .rateLimited }
                return []
            },
            now: { clock.date }
        )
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
}
