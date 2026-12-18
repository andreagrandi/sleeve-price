import Observation
import SleevePriceKit

/// Loads a master, its vinyl pressings and each pressing's marketplace stats, a few at a time.
@Observable
@MainActor
final class ResultModel {
    /// The Discogs calls the model needs. Tests replace them with stubs.
    struct Loader: Sendable {
        var master: @Sendable (_ id: Int) async throws(DiscogsError) -> Master
        var versions: @Sendable (_ masterID: Int, _ page: Int) async throws(DiscogsError) -> PressingPage
        var stats: @Sendable (_ releaseID: Int, _ currency: Currency) async throws(DiscogsError) -> PressingStats

        static func live(client: DiscogsClient) -> Loader {
            Loader(
                master: { id throws(DiscogsError) in try await client.master(id: id) },
                versions: { masterID, page throws(DiscogsError) in
                    try await client.versions(masterID: masterID, page: page)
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
        case failed
    }

    enum LoadState: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    /// Stats are requested for this many pressings at a time.
    static let statsBatchSize = 10
    /// The next page is requested when one of this many last rows appears.
    static let pageLookahead = 5

    let masterID: Int
    let currency: Currency
    private(set) var master: Master?
    private(set) var pressings: [Pressing] = []
    private(set) var stats: [Int: StatsState] = [:]
    private(set) var nextPage: Int?
    private(set) var loadState: LoadState = .idle

    private let loader: Loader
    private var statsTasks: [Task<Void, Never>] = []
    private var pageTask: Task<Void, Never>?

    init(masterID: Int, currency: Currency = .eur, loader: Loader) {
        self.masterID = masterID
        self.currency = currency
        self.loader = loader
    }

    /// Fetches the master and the first page, then starts stats for the first pressings. Safe to call again after cancel().
    func load() async {
        if loadState != .loading, pressings.isEmpty {
            loadState = .loading
            async let masterResult = fetchMaster()
            let pageResult = await fetchPage(1)
            let masterResult2 = await masterResult
            if Task.isCancelled {
                loadState = .idle
                return
            }
            switch (masterResult2, pageResult) {
            case (.success(let master), .success(let page)):
                self.master = master
                append(page)
                loadState = .loaded
            case (.failure(let error), _), (_, .failure(let error)):
                loadState = error == .cancelled ? .idle : .failed(Self.message(for: error))
                return
            }
        }
        requestStats(startingAt: 0)
    }

    /// Called when a row becomes visible. Loads its stats if needed and the next page when near the end.
    func rowAppeared(releaseID: Int) {
        guard let index = pressings.firstIndex(where: { $0.releaseID == releaseID }) else { return }
        if stats[releaseID] == nil {
            requestStats(startingAt: index)
        }
        if index >= pressings.count - Self.pageLookahead {
            loadNextPage()
        }
    }

    /// Cancels every pending request. Rows that were still loading are requested again when they next appear.
    func cancel() {
        statsTasks.forEach { $0.cancel() }
        statsTasks = []
        pageTask?.cancel()
        pageTask = nil
        stats = stats.filter { $0.value != .loading }
        if loadState == .loading { loadState = .idle }
    }

    /// Waits for the requests started so far. Tests use it instead of sleeping.
    func settle() async {
        for task in statsTasks { await task.value }
        await pageTask?.value
    }

    /// What the header headline shows, based on the stats loaded so far.
    enum HeadlineState: Equatable {
        case loading
        case nothingForSale
        case summary(PriceSummary)
    }

    var headline: HeadlineState {
        let loaded = stats.values.compactMap { state -> PressingStats? in
            if case .loaded(let value) = state { value } else { nil }
        }
        if let summary = PriceSummary.make(from: loaded) { return .summary(summary) }
        // Keep shimmering only while some stats can still arrive, so failed requests do not shimmer forever.
        let stillLoading = stats.isEmpty || stats.values.contains(.loading)
        return loaded.isEmpty && stillLoading ? .loading : .nothingForSale
    }

    /// The text for a row's price line, or nil while its stats are still loading.
    func priceLine(for pressing: Pressing, formatter: PriceFormatter = PriceFormatter()) -> String? {
        switch stats[pressing.releaseID] {
        case .none, .loading:
            return nil
        case .failed:
            return "Price unavailable"
        case .loaded(let stats):
            guard let price = stats.lowestPrice, stats.forSaleCount > 0, !stats.blockedFromSale else {
                return "None for sale"
            }
            return "\(formatter.fromPrice(price)) · \(stats.forSaleCount) for sale"
        }
    }

    private func append(_ page: PressingPage) {
        let known = Set(pressings.map(\.releaseID))
        pressings += page.pressings.filter { !known.contains($0.releaseID) }
        nextPage = page.nextPage
    }

    private func loadNextPage() {
        guard pageTask == nil, let page = nextPage, loadState == .loaded else { return }
        pageTask = Task { [weak self, loader, masterID] in
            let result: Result<PressingPage, DiscogsError>
            do throws(DiscogsError) {
                result = .success(try await loader.versions(masterID, page))
            } catch {
                result = .failure(error)
            }
            // After cancel() a newer task may own pageTask, so a cancelled one leaves it alone.
            guard let self, !Task.isCancelled else { return }
            if case .success(let loaded) = result {
                append(loaded)
            }
            pageTask = nil
        }
    }

    /// Requests stats for the next unrequested pressings from `index`, at most one batch.
    private func requestStats(startingAt index: Int) {
        let ids = pressings.dropFirst(index)
            .map(\.releaseID)
            .filter { stats[$0] == nil }
            .prefix(Self.statsBatchSize)
        guard !ids.isEmpty else { return }
        for id in ids { stats[id] = .loading }

        let batch = Array(ids)
        let task = Task { [weak self, loader, currency] in
            await withTaskGroup(of: (Int, Result<PressingStats, DiscogsError>).self) { group in
                for id in batch {
                    group.addTask {
                        do throws(DiscogsError) {
                            return (id, .success(try await loader.stats(id, currency)))
                        } catch {
                            return (id, .failure(error))
                        }
                    }
                }
                for await (id, result) in group {
                    // cancel() already cleared these rows, and a newer batch may be loading them.
                    if Task.isCancelled { break }
                    self?.record(result, for: id)
                }
            }
        }
        statsTasks.append(task)
    }

    private func record(_ result: Result<PressingStats, DiscogsError>, for id: Int) {
        switch result {
        case .success(let value):
            stats[id] = .loaded(value)
        case .failure(.cancelled):
            if stats[id] == .loading { stats[id] = nil }
        case .failure:
            stats[id] = .failed
        }
    }

    private func fetchMaster() async -> Result<Master, DiscogsError> {
        do throws(DiscogsError) {
            return .success(try await loader.master(masterID))
        } catch {
            return .failure(error)
        }
    }

    private func fetchPage(_ page: Int) async -> Result<PressingPage, DiscogsError> {
        do throws(DiscogsError) {
            return .success(try await loader.versions(masterID, page))
        } catch {
            return .failure(error)
        }
    }

    private static func message(for error: DiscogsError) -> String {
        switch error {
        case .offline: "You are offline. Check your connection and try again."
        case .rateLimited: "Discogs is busy. Wait a minute and try again."
        default: "Discogs could not load this album. Try again."
        }
    }
}
