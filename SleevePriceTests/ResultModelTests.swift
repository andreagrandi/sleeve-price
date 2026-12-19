import Foundation
import SleevePriceKit
import Testing
@testable import SleevePrice

/// Counts what the model asks for, and can hold stats requests open until cancelled.
private actor Recorder {
    private(set) var statsIDs: [Int] = []
    private(set) var pages: [Int] = []
    private(set) var cancelledStats = 0

    func recordStats(_ id: Int) { statsIDs.append(id) }
    func recordPage(_ page: Int) { pages.append(page) }
    func recordCancelled() { cancelledStats += 1 }
}

@MainActor
struct ResultModelTests {
    private func pressing(_ id: Int) -> Pressing {
        Pressing(
            releaseID: id, title: "Let It Be", country: "UK", year: 1970, label: "Apple Records",
            catalogueNumber: "PCS 7096", formatDescription: "LP, Album", thumbURL: nil
        )
    }

    private func page(_ ids: Range<Int>, next: Int?) -> PressingPage {
        PressingPage(pressings: ids.map(pressing), nextPage: next, availableCountries: [], availableYears: [])
    }

    private let master = Master(id: 1, artist: "The Beatles", title: "Let It Be", year: 1970, coverURL: nil, mainReleaseID: nil)
    private let stats = PressingStats(
        lowestPrice: Price(amount: Decimal(string: "24.10")!, currencyCode: "EUR"), forSaleCount: 3, blockedFromSale: false
    )

    private func model(
        recorder: Recorder,
        hangStats: Bool = false,
        stats statsFor: @escaping @Sendable (Int) -> Result<PressingStats, DiscogsError>? = { _ in nil }
    ) -> ResultModel {
        let master = master
        let defaultStats = stats
        let loader = ResultModel.Loader(
            master: { _ in master },
            versions: { _, number throws(DiscogsError) in
                await recorder.recordPage(number)
                return number == 1 ? PressingPage(
                    pressings: (1...50).map { id in
                        Pressing(releaseID: id, title: "T", country: "UK", year: 1970, label: nil,
                                 catalogueNumber: nil, formatDescription: "LP", thumbURL: nil)
                    },
                    nextPage: 2, availableCountries: [], availableYears: []
                ) : PressingPage(
                    pressings: (51...60).map { id in
                        Pressing(releaseID: id, title: "T", country: "UK", year: 1970, label: nil,
                                 catalogueNumber: nil, formatDescription: "LP", thumbURL: nil)
                    },
                    nextPage: nil, availableCountries: [], availableYears: []
                )
            },
            stats: { id, _ throws(DiscogsError) in
                await recorder.recordStats(id)
                if hangStats {
                    do {
                        try await Task.sleep(for: .seconds(30))
                    } catch {
                        await recorder.recordCancelled()
                        throw .cancelled
                    }
                }
                switch statsFor(id) {
                case .success(let value): return value
                case .failure(let error): throw error
                case nil: return defaultStats
                }
            }
        )
        return ResultModel(masterID: 1, loader: loader)
    }

    @Test func openingAMasterRequestsStatsForNoMoreThanTheFirstTen() async {
        let recorder = Recorder()
        let model = model(recorder: recorder)
        await model.load()
        await model.settle()
        let ids = await recorder.statsIDs
        #expect(model.pressings.count == 50)
        #expect(ids.count == 10)
        #expect(Set(ids) == Set(1...10))
        #expect(await recorder.pages == [1])
    }

    @Test func aRowBeyondTheFirstBatchRequestsTheNextTenUnrequested() async {
        let recorder = Recorder()
        let model = model(recorder: recorder)
        await model.load()
        await model.settle()
        model.rowAppeared(releaseID: 11)
        await model.settle()
        let ids = await recorder.statsIDs
        #expect(Set(ids) == Set(1...20))
        #expect(ids.count == 20)
    }

    @Test func reachingTheEndRequestsTheNextPageOnceAndItsRowsLoadStatsWhenTheyAppear() async {
        let recorder = Recorder()
        let model = model(recorder: recorder)
        await model.load()
        await model.settle()
        model.rowAppeared(releaseID: 46)
        model.rowAppeared(releaseID: 47)
        await model.settle()
        #expect(await recorder.pages == [1, 2])
        #expect(model.pressings.count == 60)
        #expect(model.nextPage == nil)
        model.rowAppeared(releaseID: 51)
        await model.settle()
        let ids = await recorder.statsIDs
        #expect(Set(ids).isSuperset(of: Set(51...60)))
    }

    @Test func leavingTheScreenCancelsPendingStatsRequests() async {
        let recorder = Recorder()
        let model = model(recorder: recorder, hangStats: true)
        await model.load()
        for _ in 0..<50 where await recorder.statsIDs.count < 10 { await Task.yield() }
        model.cancel()
        for _ in 0..<200 where await recorder.cancelledStats < 10 { await Task.yield() }
        #expect(await recorder.cancelledStats == 10)
        #expect(model.stats.isEmpty)
    }

    @Test func stoppedRowsAreRequestedAgainAfterCancel() async {
        let recorder = Recorder()
        let model = model(recorder: recorder)
        await model.load()
        model.cancel()
        await model.load()
        await model.settle()
        #expect(model.stats.count == 10)
        #expect(model.stats.values.allSatisfy { if case .loaded = $0 { true } else { false } })
    }

    @Test func priceLineShowsFromPriceAndCount() async {
        let recorder = Recorder()
        let model = model(recorder: recorder)
        await model.load()
        #expect(model.priceLine(for: model.pressings[0]) == nil)
        await model.settle()
        let formatter = PriceFormatter(locale: .init(identifier: "en_US"))
        #expect(model.priceLine(for: model.pressings[0], formatter: formatter) == "from €25 · 3 for sale")
    }

    @Test func noCopiesForSaleShowsNoneForSale() async {
        let none = PressingStats(lowestPrice: nil, forSaleCount: 0, blockedFromSale: false)
        let blocked = PressingStats(
            lowestPrice: Price(amount: 5, currencyCode: "EUR"), forSaleCount: 2, blockedFromSale: true
        )
        let recorder = Recorder()
        let model = model(recorder: recorder) { id in
            switch id {
            case 1: .success(none)
            case 2: .success(blocked)
            default: nil
            }
        }
        await model.load()
        await model.settle()
        #expect(model.priceLine(for: model.pressings[0]) == "None for sale")
        #expect(model.priceLine(for: model.pressings[1]) == "None for sale")
    }

    @Test func aStatsErrorOnlyAffectsItsOwnRow() async {
        let recorder = Recorder()
        let model = model(recorder: recorder) { id in id == 3 ? .failure(.server(status: 500)) : nil }
        await model.load()
        await model.settle()
        #expect(model.priceLine(for: model.pressings[2]) == "Price unavailable")
        #expect(model.priceLine(for: model.pressings[0]) != "Price unavailable")
    }

    @Test func aVersionsErrorShowsAMessage() async {
        let loader = ResultModel.Loader(
            master: { _ in Master(id: 1, artist: nil, title: "T", year: nil, coverURL: nil, mainReleaseID: nil) },
            versions: { _, _ throws(DiscogsError) in throw .offline },
            stats: { _, _ throws(DiscogsError) in throw .offline }
        )
        let model = ResultModel(masterID: 1, loader: loader)
        await model.load()
        if case .failed(let message) = model.loadState {
            #expect(!message.isEmpty)
        } else {
            Issue.record("Expected a failed load state")
        }
    }

    @Test func headlineIsLoadingBeforeAnyStatsArrive() async {
        let model = model(recorder: Recorder())
        #expect(model.headline == .loading)
    }

    @Test func headlineChangesAsMoreStatsLoad() async {
        let cheaper = PressingStats(
            lowestPrice: Price(amount: 5, currencyCode: "EUR"), forSaleCount: 2, blockedFromSale: false
        )
        let model = model(recorder: Recorder()) { id in id >= 11 ? .success(cheaper) : nil }
        await model.load()
        await model.settle()
        guard case .summary(let first) = model.headline else { Issue.record("Expected a summary"); return }
        #expect(first.lowestPrice.amount == Decimal(string: "24.10"))
        #expect(first.copiesForSale == 30)
        #expect(first.pressingsForSale == 10)

        model.rowAppeared(releaseID: 11)
        await model.settle()
        guard case .summary(let second) = model.headline else { Issue.record("Expected a summary"); return }
        #expect(second.lowestPrice.amount == 5)
        #expect(second.copiesForSale == 50)
        #expect(second.pressingsForSale == 20)
    }

    @Test func headlineSaysNothingForSaleWhenEveryLoadedPressingHasNone() async {
        let none = PressingStats(lowestPrice: nil, forSaleCount: 0, blockedFromSale: false)
        let model = model(recorder: Recorder()) { _ in .success(none) }
        await model.load()
        await model.settle()
        #expect(model.headline == .nothingForSale)
    }
}
