import Foundation
import Observation
import SleevePriceKit

/// Loads a master, its vinyl pressings and each pressing's marketplace stats, a few at a time.
@Observable
@MainActor
final class ResultModel {
    /// The Discogs calls the model needs. Tests replace them with stubs.
    struct Loader: Sendable {
        var master: @Sendable (_ id: Int) async throws(DiscogsError) -> Master
        var versions: @Sendable (_ masterID: Int, _ filters: PressingFilters, _ page: Int) async throws(DiscogsError) -> PressingPage
        var stats: @Sendable (_ releaseID: Int, _ currency: Currency) async throws(DiscogsError) -> PressingStats

        static func live(client: DiscogsClient) -> Loader {
            Loader(
                master: { id throws(DiscogsError) in try await client.master(id: id) },
                versions: { masterID, filters, page throws(DiscogsError) in
                    try await client.versions(masterID: masterID, filters: filters, page: page)
                },
                stats: { releaseID, currency throws(DiscogsError) in
                    try await client.stats(releaseID: releaseID, currency: currency)
                }
            )
        }
    }

    enum StatsState: Equatable {
        case loading
        case loaded(PressingStats)
        case failed(DiscogsError)
    }

    enum LoadState: Equatable {
        case idle
        case loading
        case loaded
        case failed(DiscogsError)
    }

    /// Stats requested when a list opens, and by one "For sale only" top-up.
    static let statsBatchSize = 4
    /// "For sale only" keeps loading until this many rows are listed.
    static let forSaleFillTarget = 10
    /// The next page is requested when one of this many last rows appears.
    static let pageLookahead = 5

    let source: ResultSource
    private let masterID: Int?
    /// The pressing found by code. It is pinned first and stays listed whatever the filters are.
    let scannedPressing: Pressing?
    let scannedCode: ScannedCode?
    /// Read at every stats request, so a changed currency applies to the next one.
    private let currencyProvider: @MainActor () -> Currency
    /// Read on every tap, so a setting changed in Settings applies to the next link.
    private let listingSettingsProvider: @MainActor () -> ListingSettings
    /// The currency the stats in `stats` were requested in.
    private var statsCurrency: Currency
    var currency: Currency { currencyProvider() }
    private(set) var master: Master?
    private(set) var pressings: [Pressing] = []
    private(set) var stats: [Int: StatsState] = [:]
    private(set) var nextPage: Int?
    /// Set when the next page failed. The page is requested again only after the user does something.
    private(set) var pageError: DiscogsError?
    private(set) var loadState: LoadState = .idle
    private(set) var filters = PressingFilters()
    /// Facet values from the first unfiltered load, so choosing one does not shrink the menus.
    private(set) var availableCountries: [String] = []
    private(set) var availableYears: [Int] = []

    private let loader: Loader
    private let preferredCountry: String?
    private var hasLoadedFacets = false
    /// The rows on screen now. No view reads it, so a change must not redraw anything.
    @ObservationIgnored private var visibleIDs: Set<Int> = []
    private var reloadTask: Task<Void, Never>?
    private var statsTasks: [Task<Void, Never>] = []
    private var pageTask: Task<Void, Never>?
    private var retryGate: RetryGate

    init(
        source: ResultSource,
        currency: @escaping @MainActor () -> Currency = { .eur },
        listingSettings: @escaping @MainActor () -> ListingSettings = { ListingSettings() },
        preferredCountry: String? = nil,
        loader: Loader,
        now: @escaping () -> Date = Date.init
    ) {
        retryGate = RetryGate(now: now)
        self.source = source
        self.listingSettingsProvider = listingSettings
        self.currencyProvider = currency
        self.statsCurrency = currency()
        self.preferredCountry = preferredCountry
        self.loader = loader
        switch source {
        case .master(let id, let album):
            masterID = id
            scannedPressing = nil
            scannedCode = nil
            // A master search hit has the same header fields as the master, so no request is needed for them.
            if let album, album.artist != nil, let coverURL = album.coverURL {
                master = Self.master(from: album, coverURL: coverURL)
            }
        case .scannedRelease(let release, let code):
            // The master is still requested: the year and cover of the scanned pressing are not the album's.
            masterID = release.masterID
            scannedPressing = Self.pressing(from: release)
            scannedCode = code
        }
        pressings = scannedPressing.map { [$0] } ?? []
    }

    convenience init(masterID: Int, preferredCountry: String? = nil, loader: Loader) {
        self.init(source: .master(id: masterID, album: nil), preferredCountry: preferredCountry, loader: loader)
    }

    /// The Discogs listings of one pressing.
    func listingURL(for pressing: Pressing) -> URL {
        MarketplaceLinks.pressing(releaseID: pressing.releaseID, settings: listingSettingsProvider())
    }

    /// The listings of every vinyl pressing of the master. Nil when the release has no master.
    var allListingsURL: URL? {
        masterID.map { MarketplaceLinks.master(masterID: $0, settings: listingSettingsProvider()) }
    }

    /// What "See listings on Discogs" opens: the master's listings, or the scanned pressing's when there is no master.
    var seeListingsURL: URL? {
        allListingsURL ?? scannedPressing.map(listingURL(for:))
    }

    /// The discogs.com page holding the data: the master's, or the scanned release's when there is no master.
    var attributionURL: URL? {
        if let masterID { return DiscogsPages.masterPage(masterID: masterID) }
        return scannedPressing.map { DiscogsPages.releasePage(releaseID: $0.releaseID) }
    }

    /// Filters only make sense when there is a master to list pressings from.
    var hasMaster: Bool { masterID != nil }

    private static func pressing(from release: SearchResult) -> Pressing {
        Pressing(
            releaseID: release.id,
            title: release.title,
            country: release.country,
            year: release.year,
            label: release.labels.first,
            catalogueNumber: release.catalogueNumber,
            formatDescription: release.formats.filter { $0 != "Vinyl" }.joined(separator: ", "),
            thumbURL: release.thumbURL
        )
    }

    private static func master(from result: SearchResult, coverURL: URL?) -> Master {
        Master(
            id: result.id, artist: result.artist, title: result.title, year: result.year,
            coverURL: coverURL, mainReleaseID: nil
        )
    }

    /// The pressings to show. "For sale only" hides those whose loaded stats show nothing to buy.
    var visiblePressings: [Pressing] {
        guard filters.forSaleOnly else { return pressings }
        return pressings.filter { pressing in
            pressing.releaseID == scannedPressing?.releaseID || !isUnavailableForSale(pressing)
        }
    }

    /// Changing the country or year reloads page 1 with the new filter. Stats already loaded are reused.
    func selectCountry(_ country: String?) {
        guard country != filters.country else { return }
        filters.country = country
        restart()
    }

    func selectYear(_ year: Int?) {
        guard year != filters.year else { return }
        filters.year = year
        restart()
    }

    func setForSaleOnly(_ isOn: Bool) {
        filters.forSaleOnly = isOn
        allowPageRetry()
        topUpIfNeeded()
    }

    /// True while "For sale only" has too few rows to show and more can still load.
    var isFilling: Bool {
        guard filters.forSaleOnly, loadState == .loaded, visiblePressings.count < Self.forSaleFillTarget else {
            return false
        }
        return hasUnrequestedPressings || isRequestInFlight || (nextPage != nil && pageError == nil)
    }

    private var hasUnrequestedPressings: Bool {
        pressings.contains { stats[$0.releaseID] == nil }
    }

    private var isRequestInFlight: Bool {
        pageTask != nil || stats.values.contains(.loading)
    }

    /// With "For sale only" on and a short list, loads the next batch or page. One request group at a time.
    private func topUpIfNeeded() {
        guard filters.forSaleOnly, loadState == .loaded, visiblePressings.count < Self.forSaleFillTarget,
              !isRequestInFlight else { return }
        if hasUnrequestedPressings {
            let unrequested = pressings.map(\.releaseID).filter { stats[$0] == nil }
            requestStats(for: Array(unrequested.prefix(Self.statsBatchSize)))
        } else if pageError == nil {
            // A failed page would fail again at once and use up the limit every guest shares.
            loadNextPage()
        }
    }

    /// Fetches the master and the first page, then starts stats for the first pressings. Safe to call again after cancel().
    func load() async {
        guard loadState != .loading else { return }
        if loadState == .loaded {
            // Back on screen after cancel(): the rows that were still loading are requested again.
            // If the currency changed meanwhile, the saved stats are stale and requested again too.
            allowPageRetry()
            requestFirstStats()
            return
        }
        guard let masterID else {
            loadWithoutMaster()
            return
        }
        if hasLoadedFacets {
            await reload()
            return
        }
        loadState = .loading
        async let masterResult = fetchMaster(masterID)
        // The unfiltered first page gives the facet values and, when no preferred country applies, the list itself.
        let pageResult = await fetchPage(masterID, 1, filters: PressingFilters())
        let masterOutcome = await masterResult
        if Task.isCancelled {
            loadState = .idle
            return
        }
        switch (masterOutcome, pageResult) {
        case (.success(let master), .success(let page)):
            self.master = master
            availableCountries = page.availableCountries
            availableYears = page.availableYears
            hasLoadedFacets = true
            if let preferredCountry, page.availableCountries.contains(preferredCountry) {
                filters.country = preferredCountry
                await reload()
                return
            }
            append(page)
            loadState = .loaded
        case (.failure(let error), _), (_, .failure(let error)):
            recordLoadFailure(error)
            return
        }
        requestFirstStats()
    }

    private func recordLoadFailure(_ error: DiscogsError) {
        if error == .cancelled {
            loadState = .idle
            return
        }
        retryGate.block(for: .content(for: error))
        loadState = .failed(error)
    }

    /// A release with no master shows only itself, with the header taken from the search result.
    private func loadWithoutMaster() {
        if case .scannedRelease(let release, _) = source {
            master = Self.master(from: release, coverURL: release.coverURL ?? release.thumbURL)
        }
        loadState = .loaded
        requestFirstStats()
    }

    /// Called when a row scrolls on or off screen. Loads its stats if needed and the next page when near the end.
    func rowVisibilityChanged(releaseID: Int, isVisible: Bool) {
        guard isVisible else {
            visibleIDs.remove(releaseID)
            return
        }
        guard let index = pressings.firstIndex(where: { $0.releaseID == releaseID }) else { return }
        visibleIDs.insert(releaseID)
        requestStats(for: [releaseID])
        if index >= pressings.count - Self.pageLookahead, canRetry {
            loadNextPage()
        }
    }

    /// Lets a user action request the failed page again, unless a rate limit still runs.
    private func allowPageRetry() {
        if canRetry { pageError = nil }
    }

    /// Cancels every pending request. Rows that were still loading are requested again when they next appear.
    func cancel() {
        reloadTask?.cancel()
        reloadTask = nil
        statsTasks.forEach { $0.cancel() }
        statsTasks = []
        pageTask?.cancel()
        pageTask = nil
        stats = stats.filter { $0.value != .loading }
        if loadState == .loading { loadState = .idle }
    }

    /// Waits for the requests started so far. Tests use it instead of sleeping.
    func settle() async {
        await reloadTask?.value
        // Top-ups can start more requests while we wait, so repeat until nothing new appears.
        while true {
            let tasks = statsTasks
            let page = pageTask
            for task in tasks { await task.value }
            await page?.value
            // A finished stats batch can start a page load, so a page that was nil above may exist now.
            if statsTasks == tasks, pageTask == nil || pageTask == page { break }
        }
    }

    /// True when "Try again" can run. A rate limit keeps it closed for a minute.
    var canRetry: Bool {
        retryGate.isOpen
    }

    /// Loads again after a failed load. Does nothing while the backoff runs.
    func retry() async {
        guard case .failed = loadState, canRetry else { return }
        retryGate.reset()
        await load()
    }

    /// Requests the stats and the page that failed again. Does nothing while the backoff runs.
    func retryStats() {
        guard canRetry else { return }
        retryGate.reset()
        pageError = nil
        stats = stats.filter { if case .failed = $0.value { false } else { true } }
        requestFirstStats()
    }

    /// Signed-in requests have their own limit, so the guest backoff no longer applies.
    func openRetryGate() {
        retryGate.reset()
    }

    /// Signs in and loads again. A cancelled sign-in changes nothing.
    func retry(afterSignIn signIn: AccountStore.SignInAttempt) async {
        guard await signIn() else { return }
        openRetryGate()
        await retry()
    }

    /// Signs in and requests the failed stats again. A cancelled sign-in changes nothing.
    func retryStats(afterSignIn signIn: AccountStore.SignInAttempt) async {
        guard await signIn() else { return }
        openRetryGate()
        retryStats()
    }

    /// What the header headline shows, based on the stats loaded so far.
    enum HeadlineState: Equatable {
        case loading
        case nothingForSale
        case failed(DiscogsError)
        case summary(PriceSummary)
    }

    /// Describes the visible pressings only, so it follows the filters.
    var headline: HeadlineState {
        // No row is left to describe, and the page that could add some failed.
        if visiblePressings.isEmpty, let pageError { return .failed(pageError) }
        let states = visiblePressings.compactMap { stats[$0.releaseID] }
        let loaded = states.compactMap { state -> PressingStats? in
            if case .loaded(let value) = state { value } else { nil }
        }
        if let summary = PriceSummary.make(from: loaded) { return .summary(summary) }
        // Keep shimmering only while some stats can still arrive, so failed requests do not shimmer forever.
        let stillLoading = states.isEmpty || states.contains(.loading)
        if loaded.isEmpty, stillLoading { return .loading }
        if loaded.isEmpty, let error = states.firstFailure { return .failed(error) }
        return .nothingForSale
    }

    /// True while some pressings have no price yet, so the headline may still change.
    var isHeadlinePartial: Bool {
        nextPage != nil || pressings.contains { pressing in
            if case .loaded = stats[pressing.releaseID] { false } else { true }
        }
    }

    /// The text for a row's price line, or nil while its stats are still loading.
    func priceLine(for pressing: Pressing, formatter: PriceFormatter = PriceFormatter()) -> String? {
        switch stats[pressing.releaseID] {
        case .none, .loading:
            return nil
        case .failed:
            return String(localized: "Price unavailable")
        case .loaded(let stats):
            guard Self.isForSale(stats), let price = stats.lowestPrice else {
                return String(localized: "None for sale")
            }
            return String(localized: "from \(formatter.amount(price)) · \(stats.forSaleCount) for sale")
        }
    }

    func isUnavailableForSale(_ pressing: Pressing) -> Bool {
        guard case .loaded(let value) = stats[pressing.releaseID] else { return false }
        return !Self.isForSale(value)
    }

    private static func isForSale(_ stats: PressingStats) -> Bool {
        stats.lowestPrice != nil && stats.forSaleCount > 0 && !stats.blockedFromSale
    }

    /// Drops the current list and loads page 1 again with the current filters.
    private func restart() {
        cancel()
        // The list view is rebuilt, so its rows report their visibility again.
        visibleIDs = []
        pressings = scannedPressing.map { [$0] } ?? []
        nextPage = nil
        pageError = nil
        loadState = .loading
        reloadTask = Task { [weak self] in
            await self?.reload()
        }
    }

    private func reload() async {
        guard let masterID else { return }
        loadState = .loading
        let result = await fetchPage(masterID, 1, filters: filters)
        if Task.isCancelled {
            if loadState == .loading { loadState = .idle }
            return
        }
        switch result {
        case .success(let page):
            pressings = scannedPressing.map { [$0] } ?? []
            append(page)
            loadState = .loaded
            requestFirstStats()
        case .failure(let error):
            recordLoadFailure(error)
        }
    }

    private func append(_ page: PressingPage) {
        let known = Set(pressings.map(\.releaseID))
        pressings += page.pressings.filter { !known.contains($0.releaseID) }
        nextPage = page.nextPage
    }

    private func loadNextPage() {
        guard pageTask == nil, let page = nextPage, let masterID, loadState == .loaded else { return }
        pageError = nil
        pageTask = Task { [weak self, loader, masterID, filters] in
            let result: Result<PressingPage, DiscogsError>
            do throws(DiscogsError) {
                result = .success(try await loader.versions(masterID, filters, page))
            } catch {
                result = .failure(error)
            }
            // After cancel() a newer task may own pageTask, so a cancelled one leaves it alone.
            guard let self, !Task.isCancelled else { return }
            pageTask = nil
            switch result {
            case .success(let loaded):
                append(loaded)
            case .failure(.cancelled):
                return
            case .failure(let error):
                pageError = error
                if error == .rateLimited { retryGate.block(for: .content(for: error)) }
            }
            topUpIfNeeded()
        }
    }

    private func refreshStatsForCurrencyChange() {
        let current = currency
        guard current != statsCurrency else { return }
        statsCurrency = current
        statsTasks.forEach { $0.cancel() }
        statsTasks = []
        stats = [:]
    }

    /// Requests the first batch and the rows on screen. A fixed window, so calling it again loads nothing further down.
    private func requestFirstStats() {
        requestStats(for: pressings.enumerated()
            .filter { $0.offset < Self.statsBatchSize || visibleIDs.contains($0.element.releaseID) }
            .map(\.element.releaseID))
        // With nothing left to request, no task finishes to carry on a "For sale only" fill.
        topUpIfNeeded()
    }

    /// Requests the stats of the given pressings, skipping those already requested.
    private func requestStats(for ids: [Int]) {
        refreshStatsForCurrencyChange()
        let batch = ids.filter { stats[$0] == nil }
        guard !batch.isEmpty else { return }
        for id in batch { stats[id] = .loading }

        let currency = statsCurrency
        let task = Task { [weak self, loader, currency] in
            await withTaskGroup(of: (Int, Result<PressingStats, DiscogsError>).self) { group in
                for id in batch {
                    group.addTask {
                        // Returning the tuple from inside the typed-throws do block made optimised builds
                        // report every id as 0, so no row got its price. Build the result first.
                        let result: Result<PressingStats, DiscogsError>
                        do throws(DiscogsError) {
                            result = .success(try await loader.stats(id, currency))
                        } catch {
                            result = .failure(error)
                        }
                        return (id, result)
                    }
                }
                for await (id, result) in group {
                    // cancel() already cleared these rows, and a newer batch may be loading them.
                    if Task.isCancelled { break }
                    self?.record(result, for: id)
                }
            }
            if !Task.isCancelled { self?.topUpIfNeeded() }
        }
        statsTasks.append(task)
    }

    private func record(_ result: Result<PressingStats, DiscogsError>, for id: Int) {
        switch result {
        case .success(let value):
            stats[id] = .loaded(value)
        case .failure(.cancelled):
            if stats[id] == .loading { stats[id] = nil }
        case .failure(let error):
            stats[id] = .failed(error)
            if error == .rateLimited { retryGate.block(for: .content(for: error)) }
        }
    }

    private func fetchMaster(_ masterID: Int) async -> Result<Master, DiscogsError> {
        // Already known from the search result.
        if let master { return .success(master) }
        do throws(DiscogsError) {
            return .success(try await loader.master(masterID))
        } catch {
            return .failure(error)
        }
    }

    private func fetchPage(_ masterID: Int, _ page: Int, filters: PressingFilters) async -> Result<PressingPage, DiscogsError> {
        do throws(DiscogsError) {
            return .success(try await loader.versions(masterID, filters, page))
        } catch {
            return .failure(error)
        }
    }
}

private extension Array where Element == ResultModel.StatsState {
    /// The error of the first failed request.
    var firstFailure: DiscogsError? {
        for state in self {
            if case .failed(let error) = state { return error }
        }
        return nil
    }
}
