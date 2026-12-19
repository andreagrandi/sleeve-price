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
            versions: { _, _, number throws(DiscogsError) in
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

    @Test func aVersionsErrorFailsTheLoadWithThatError() async {
        let loader = ResultModel.Loader(
            master: { _ in Master(id: 1, artist: nil, title: "T", year: nil, coverURL: nil, mainReleaseID: nil) },
            versions: { _, _, _ throws(DiscogsError) in throw .offline },
            stats: { _, _ throws(DiscogsError) in throw .offline }
        )
        let model = ResultModel(masterID: 1, loader: loader)
        await model.load()
        #expect(model.loadState == .failed(.offline))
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
        #expect(model.seeListingsURL != nil)
    }

    @Test func headlineIsFailedWhenEveryStatsRequestFailedOffline() async {
        let model = model(recorder: Recorder()) { _ in .failure(.offline) }
        await model.load()
        await model.settle()
        #expect(model.headline == .failed(.offline))
    }

    @Test func headlineIsNothingForSaleWhenSomeStatsLoadedWithNoneForSaleAndOthersFailed() async {
        let none = PressingStats(lowestPrice: nil, forSaleCount: 0, blockedFromSale: false)
        let model = model(recorder: Recorder()) { id in id == 1 ? .success(none) : .failure(.offline) }
        await model.load()
        await model.settle()
        #expect(model.headline == .nothingForSale)
    }

    @Test func retryStatsRequestsTheFailedRowsAgain() async {
        let recorder = Recorder()
        let failing = FailureSwitch()
        let model = model(recorder: recorder) { _ in failing.isOn ? .failure(.offline) : nil }
        await model.load()
        await model.settle()
        #expect(model.headline == .failed(.offline))
        failing.isOn = false
        model.retryStats()
        await model.settle()
        guard case .summary = model.headline else { Issue.record("Expected a summary"); return }
        #expect(await recorder.statsIDs.count == 20)
    }

    @Test func retryReloadsAfterAFailedLoad() async {
        let failing = FailureSwitch()
        let master = master
        let loader = ResultModel.Loader(
            master: { _ in master },
            versions: { _, _, _ throws(DiscogsError) in
                if failing.isOn { throw .offline }
                return PressingPage(pressings: [], nextPage: nil, availableCountries: [], availableYears: [])
            },
            stats: { _, _ throws(DiscogsError) in throw .offline }
        )
        let model = ResultModel(masterID: 1, loader: loader)
        await model.load()
        #expect(model.loadState == .failed(.offline))
        failing.isOn = false
        await model.retry()
        #expect(model.loadState == .loaded)
    }

    @Test func rateLimitedLoadKeepsRetryClosedForAMinute() async {
        let clock = TestClock()
        let calls = CallCounter()
        let master = master
        let loader = ResultModel.Loader(
            master: { _ in master },
            versions: { _, _, _ throws(DiscogsError) in
                calls.count += 1
                throw .rateLimited
            },
            stats: { _, _ throws(DiscogsError) in throw .rateLimited }
        )
        let model = ResultModel(source: .master(id: 1), loader: loader, now: { clock.date })
        await model.load()
        #expect(model.loadState == .failed(.rateLimited))
        #expect(!model.canRetry)
        clock.advance(by: 59)
        #expect(!model.canRetry)
        await model.retry()
        #expect(calls.count == 1)
        clock.advance(by: 1)
        #expect(model.canRetry)
        await model.retry()
        #expect(calls.count == 2)
    }

    // MARK: Filters

    private actor FilterRecorder {
        private(set) var filters: [PressingFilters] = []
        func record(_ value: PressingFilters) { filters.append(value) }
    }

    /// Unfiltered requests return pressings 1 to 10. Any country filter returns pressings 1 to 5.
    /// Pressings 1 to 5 cost 30 with 2 copies, the others cost 4 with 1 copy.
    private func filterModel(
        recorder: FilterRecorder,
        preferredCountry: String? = nil,
        countries: [String] = ["US", "UK"],
        zeroCopies: Set<Int> = []
    ) -> ResultModel {
        let master = master
        let loader = ResultModel.Loader(
            master: { _ in master },
            versions: { _, filters, _ throws(DiscogsError) in
                await recorder.record(filters)
                let ids = filters.country == nil ? Array(1...10) : Array(1...5)
                return PressingPage(
                    pressings: ids.map { id in
                        Pressing(releaseID: id, title: "T", country: filters.country ?? "US", year: 1970, label: nil,
                                 catalogueNumber: nil, formatDescription: "LP", thumbURL: nil)
                    },
                    nextPage: nil, availableCountries: countries, availableYears: [1970, 1971]
                )
            },
            stats: { id, _ throws(DiscogsError) in
                if zeroCopies.contains(id) {
                    return PressingStats(lowestPrice: nil, forSaleCount: 0, blockedFromSale: false)
                }
                return PressingStats(
                    lowestPrice: Price(amount: id <= 5 ? 30 : 4, currencyCode: "EUR"),
                    forSaleCount: id <= 5 ? 2 : 1,
                    blockedFromSale: false
                )
            }
        )
        return ResultModel(masterID: 1, preferredCountry: preferredCountry, loader: loader)
    }

    @Test func choosingACountryAndYearSendsThemInTheVersionsRequest() async {
        let recorder = FilterRecorder()
        let model = filterModel(recorder: recorder)
        await model.load()
        model.selectCountry("UK")
        await model.settle()
        model.selectYear(1970)
        await model.settle()
        let sent = await recorder.filters
        #expect(sent == [
            PressingFilters(),
            PressingFilters(country: "UK"),
            PressingFilters(country: "UK", year: 1970)
        ])
    }

    @Test func menusKeepTheValuesFromTheUnfilteredLoad() async {
        let model = filterModel(recorder: FilterRecorder())
        await model.load()
        model.selectCountry("UK")
        await model.settle()
        #expect(model.availableCountries == ["US", "UK"])
        #expect(model.availableYears == [1970, 1971])
    }

    @Test func forSaleOnlyHidesZeroCopiesAndKeepsPressingsWithoutStats() async {
        let model = filterModel(recorder: FilterRecorder(), zeroCopies: [1, 2])
        await model.load()
        await model.settle()
        model.setForSaleOnly(true)
        // Pressings 1 and 2 have loaded stats with nothing for sale. The rest are loaded with copies.
        #expect(model.visiblePressings.map(\.releaseID) == Array(3...10))
    }

    @Test func forSaleOnlyKeepsPressingsWhoseStatsAreStillLoading() async {
        let model = model(recorder: Recorder(), hangStats: true)
        await model.load()
        model.setForSaleOnly(true)
        #expect(model.visiblePressings.count == 50)
        model.cancel()
    }

    @Test func preferredCountryIsSelectedWhenTheMasterHasIt() async {
        let recorder = FilterRecorder()
        let model = filterModel(recorder: recorder, preferredCountry: "UK")
        await model.load()
        await model.settle()
        #expect(model.filters.country == "UK")
        #expect(await recorder.filters == [PressingFilters(), PressingFilters(country: "UK")])
        #expect(model.pressings.count == 5)
    }

    @Test func preferredCountryIsIgnoredWhenTheMasterHasNoPressingFromIt() async {
        let recorder = FilterRecorder()
        let model = filterModel(recorder: recorder, preferredCountry: "Italy")
        await model.load()
        await model.settle()
        #expect(model.filters.country == nil)
        #expect(await recorder.filters == [PressingFilters()])
        #expect(model.pressings.count == 10)
    }

    @Test func headlineAndCountLineFollowTheFilters() async {
        let model = filterModel(recorder: FilterRecorder())
        await model.load()
        await model.settle()
        guard case .summary(let all) = model.headline else { Issue.record("Expected a summary"); return }
        #expect(all.lowestPrice.amount == 4)
        #expect(all.copiesForSale == 15)
        #expect(all.pressingsForSale == 10)

        model.selectCountry("UK")
        await model.settle()
        guard case .summary(let uk) = model.headline else { Issue.record("Expected a summary"); return }
        #expect(uk.lowestPrice.amount == 30)
        #expect(uk.copiesForSale == 10)
        #expect(uk.pressingsForSale == 5)
    }

    @Test func forSaleOnlyKeepsLoadingWhileTheVisibleListIsShort() async {
        let recorder = Recorder()
        let master = master
        let forSale = stats
        let pressing: @Sendable (Int) -> Pressing = { id in
            Pressing(releaseID: id, title: "T", country: "UK", year: 1970, label: nil,
                     catalogueNumber: nil, formatDescription: "LP", thumbURL: nil)
        }
        // Pressings 1 to 10 have nothing for sale. Page 1 stops at 15, page 2 has 16 to 30.
        let loader = ResultModel.Loader(
            master: { _ in master },
            versions: { _, _, number throws(DiscogsError) in
                await recorder.recordPage(number)
                // A slow page 2 makes settle() prove it waits for a page that a top-up starts.
                if number == 2 { try? await Task.sleep(for: .milliseconds(200)) }
                return number == 1
                    ? PressingPage(pressings: (1...15).map(pressing), nextPage: 2, availableCountries: [], availableYears: [])
                    : PressingPage(pressings: (16...30).map(pressing), nextPage: nil, availableCountries: [], availableYears: [])
            },
            stats: { id, _ throws(DiscogsError) in
                await recorder.recordStats(id)
                return id <= 10 ? PressingStats(lowestPrice: nil, forSaleCount: 0, blockedFromSale: false) : forSale
            }
        )
        let model = ResultModel(masterID: 1, loader: loader)
        await model.load()
        await model.settle()
        #expect(await recorder.statsIDs.count == 10)

        model.setForSaleOnly(true)
        await model.settle()

        // No row appeared, yet the second batch and the next page were requested.
        let ids = await recorder.statsIDs
        #expect(Set(ids).isSuperset(of: Set(11...15)))
        #expect(await recorder.pages == [1, 2])
        #expect(model.visiblePressings.map(\.releaseID).prefix(5) == [11, 12, 13, 14, 15])
        #expect(model.visiblePressings.count == 20)
        #expect(!model.isFilling)
    }

    @Test func forSaleOnlyStopsWhenNothingMoreCanLoad() async {
        let model = filterModel(recorder: FilterRecorder(), zeroCopies: Set(1...10))
        await model.load()
        model.setForSaleOnly(true)
        await model.settle()
        #expect(model.visiblePressings.isEmpty)
        #expect(!model.isFilling)
    }

    // MARK: Scanned pressing

    private func release(id: Int, masterID: Int?) -> SearchResult {
        SearchResult(
            id: id, type: "release", masterID: masterID, artist: "The Beatles", title: "Let It Be", year: 1984,
            thumbURL: nil, coverURL: nil, formats: ["Vinyl", "LP", "Album"], labels: ["Apple Records"],
            catalogueNumber: "PCS 7096", country: "Japan"
        )
    }

    private func scannedLoader(recorder: Recorder) -> ResultModel.Loader {
        let master = master
        let forSale = stats
        return ResultModel.Loader(
            master: { _ in
                await recorder.recordPage(0)
                return master
            },
            versions: { _, _, number throws(DiscogsError) in
                await recorder.recordPage(number)
                return PressingPage(
                    pressings: (1...50).map { id in
                        Pressing(releaseID: id, title: "T", country: "UK", year: 1970, label: nil,
                                 catalogueNumber: nil, formatDescription: "LP", thumbURL: nil)
                    },
                    nextPage: nil, availableCountries: ["UK", "Japan"], availableYears: [1970]
                )
            },
            stats: { id, _ throws(DiscogsError) in
                await recorder.recordStats(id)
                return forSale
            }
        )
    }

    @Test func scannedPressingIsListedFirstWithoutDuplicates() async {
        let model = ResultModel(
            source: .scannedRelease(release: release(id: 7, masterID: 1), code: .barcode("602438310364")),
            loader: scannedLoader(recorder: Recorder())
        )
        await model.load()
        await model.settle()
        let ids = model.pressings.map(\.releaseID)
        #expect(ids.first == 7)
        #expect(ids.count == 50)
        #expect(Set(ids).count == 50)
        #expect(model.pressings[0].label == "Apple Records")
        #expect(model.pressings[0].formatDescription == "LP, Album")
        #expect(model.pressings[0].country == "Japan")
        #expect(model.scannedCode == .barcode("602438310364"))
    }

    @Test func scannedPressingOutsideTheFirstTenStillLoadsItsStats() async {
        let recorder = Recorder()
        let model = ResultModel(
            source: .scannedRelease(release: release(id: 999, masterID: 1), code: nil),
            loader: scannedLoader(recorder: recorder)
        )
        await model.load()
        await model.settle()
        let ids = await recorder.statsIDs
        #expect(ids.contains(999))
        #expect(ids.count == 10)
        #expect(model.pressings.first?.releaseID == 999)
        #expect(model.priceLine(for: model.pressings[0]) != nil)
    }

    @Test func scannedPressingStaysPinnedWhateverTheFilters() async {
        let model = ResultModel(
            source: .scannedRelease(release: release(id: 999, masterID: 1), code: nil),
            loader: scannedLoader(recorder: Recorder())
        )
        await model.load()
        await model.settle()
        model.selectYear(1970)
        await model.settle()
        #expect(model.pressings.first?.releaseID == 999)
        model.setForSaleOnly(true)
        #expect(model.visiblePressings.first?.releaseID == 999)
    }

    @Test func releaseWithoutAMasterShowsOnlyItselfAndRequestsOnlyItsStats() async {
        let recorder = Recorder()
        let model = ResultModel(
            source: .scannedRelease(release: release(id: 55, masterID: nil), code: .catalogueNumber("PCS 7096")),
            loader: scannedLoader(recorder: recorder)
        )
        await model.load()
        await model.settle()
        #expect(model.pressings.map(\.releaseID) == [55])
        #expect(await recorder.pages.isEmpty)
        #expect(await recorder.statsIDs == [55])
        #expect(!model.hasMaster)
        #expect(model.master?.title == "Let It Be")
        #expect(model.master?.artist == "The Beatles")
        guard case .summary(let summary) = model.headline else { Issue.record("Expected a summary"); return }
        #expect(summary.pressingsForSale == 1)
    }

    // MARK: Currency

    private actor CurrencyRecorder {
        private(set) var currencies: [Currency] = []
        func record(_ currency: Currency) { currencies.append(currency) }
    }

    @MainActor
    private final class CurrencyBox {
        var value: Currency = .eur
    }

    @Test func aChangedCurrencyIsUsedByTheNextStatsRequests() async {
        let recorder = CurrencyRecorder()
        let box = CurrencyBox()
        let master = master
        let loader = ResultModel.Loader(
            master: { _ in master },
            versions: { _, _, _ throws(DiscogsError) in
                PressingPage(
                    pressings: (1...12).map { id in
                        Pressing(releaseID: id, title: "T", country: "UK", year: 1970, label: nil,
                                 catalogueNumber: nil, formatDescription: "LP", thumbURL: nil)
                    },
                    nextPage: nil, availableCountries: [], availableYears: []
                )
            },
            stats: { _, currency throws(DiscogsError) in
                await recorder.record(currency)
                return PressingStats(
                    lowestPrice: Price(amount: 10, currencyCode: currency.rawValue), forSaleCount: 1, blockedFromSale: false
                )
            }
        )
        let model = ResultModel(source: .master(id: 1), currency: { box.value }, loader: loader)
        await model.load()
        await model.settle()
        #expect(await recorder.currencies == Array(repeating: .eur, count: 10))

        // Settings opens on top of the result, so the result cancels and loads again when it returns.
        box.value = .gbp
        model.cancel()
        await model.load()
        await model.settle()

        let all = await recorder.currencies
        #expect(all.count == 20)
        #expect(all.suffix(10).allSatisfy { $0 == .gbp })
        guard case .loaded(let stats) = model.stats[1] else { Issue.record("Expected loaded stats"); return }
        #expect(stats.lowestPrice?.currencyCode == "GBP")
    }

    // MARK: Listings

    @MainActor
    private final class SettingsBox {
        var value = ListingSettings()
    }

    private func listingModel(source: ResultSource, box: SettingsBox) -> ResultModel {
        let master = master
        let loader = ResultModel.Loader(
            master: { _ in master },
            versions: { _, _, _ throws(DiscogsError) in
                PressingPage(pressings: [], nextPage: nil, availableCountries: [], availableYears: [])
            },
            stats: { _, _ throws(DiscogsError) in throw .offline }
        )
        return ResultModel(source: source, listingSettings: { box.value }, loader: loader)
    }

    @Test func tappingAPressingOpensTheLinkBuilderURLForItsReleaseID() {
        let box = SettingsBox()
        let model = listingModel(source: .master(id: 24212), box: box)
        let pressing = pressing(377554)
        #expect(model.listingURL(for: pressing).absoluteString
            == "https://www.discogs.com/shop/list?release=377554")
        // The settings are read on every tap.
        box.value = ListingSettings(currency: .gbp, minimumCondition: .nearMint, shipsFrom: "United Kingdom")
        #expect(model.listingURL(for: pressing) == MarketplaceLinks.pressing(releaseID: 377554, settings: box.value))
    }

    @Test func seeListingsOpensTheMastersVinylListings() {
        let box = SettingsBox()
        let model = listingModel(source: .master(id: 24212), box: box)
        #expect(model.allListingsURL?.absoluteString
            == "https://www.discogs.com/shop/list?master=24212&formatName=Vinyl")
        #expect(model.seeListingsURL == model.allListingsURL)
        box.value = ListingSettings(minimumCondition: .veryGoodPlus)
        #expect(model.allListingsURL == MarketplaceLinks.master(masterID: 24212, settings: box.value))
    }

    @Test func attributionLinksToTheMastersPage() {
        let model = listingModel(source: .master(id: 24212), box: SettingsBox())
        #expect(model.attributionURL?.absoluteString == "https://www.discogs.com/master/24212")
    }

    @Test func attributionLinksToTheReleasePageWithoutAMaster() {
        let model = listingModel(source: .scannedRelease(release: release(id: 55, masterID: nil), code: nil), box: SettingsBox())
        #expect(model.attributionURL?.absoluteString == "https://www.discogs.com/release/55")
    }

    @Test func aReleaseWithoutAMasterOpensItsOwnListings() {
        let box = SettingsBox()
        let model = listingModel(source: .scannedRelease(release: release(id: 55, masterID: nil), code: nil), box: box)
        #expect(model.allListingsURL == nil)
        #expect(model.seeListingsURL == MarketplaceLinks.pressing(releaseID: 55, settings: box.value))
    }
}
