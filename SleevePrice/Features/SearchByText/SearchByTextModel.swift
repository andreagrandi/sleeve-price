import Observation
import SleevePriceKit

/// The album a result screen should show.
struct AlbumSelection: Hashable {
    /// The master to show. Nil only for a release that has no master.
    let masterID: Int?
    /// The scanned pressing for barcode and catalogue number searches. Nil for text searches.
    let releaseID: Int?
}

/// Where a finished search sends the user.
enum SearchOutcome: Equatable {
    case noResults
    case pickAlbum([SearchResult])
    case result(AlbumSelection)
}

/// State and search logic for the search by text sheet.
@Observable
@MainActor
final class SearchByTextModel {
    typealias Search = @Sendable (SearchQuery) async throws(DiscogsError) -> [SearchResult]

    var artist = ""
    var title = ""
    var code = ""
    private(set) var isSearching = false
    private(set) var message: String?

    let recents: RecentSearchesStore
    private let search: Search

    init(recents: RecentSearchesStore, search: @escaping Search) {
        self.recents = recents
        self.search = search
    }

    /// Fills the fields from a saved search and clears the others.
    func apply(_ recent: RecentSearch) {
        artist = recent.artist ?? ""
        title = recent.title ?? ""
        code = recent.code ?? ""
    }

    var canSearch: Bool {
        query != nil
    }

    /// The code wins when it is filled. Otherwise artist and title are trimmed and empty values are dropped.
    var query: SearchQuery? {
        if let codeQuery = SearchQuery.code(code) {
            return codeQuery
        }
        let artist = Self.clean(artist)
        let title = Self.clean(title)
        guard artist != nil || title != nil else { return nil }
        return .artistTitle(artist: artist, title: title)
    }

    /// Runs the search and returns where to go next. Returns nil when nothing should happen.
    func submit() async -> SearchOutcome? {
        guard !isSearching, let query else { return nil }
        isSearching = true
        message = nil
        recents.add(recentSearch())
        defer { isSearching = false }
        do {
            let results = try await search(query)
            let outcome = Self.route(results: results, for: query)
            if outcome == .noResults {
                message = "No records found on Discogs. Check the spelling or try fewer words."
                return nil
            }
            return outcome
        } catch {
            message = Self.message(for: error)
            return nil
        }
    }

    /// The code wins, so a code search stores only the code.
    private func recentSearch() -> RecentSearch {
        if let code = Self.clean(code) {
            return RecentSearch(artist: nil, title: nil, code: code, date: .now)
        }
        return RecentSearch(artist: Self.clean(artist), title: Self.clean(title), code: nil, date: .now)
    }

    static func route(results: [SearchResult], for query: SearchQuery) -> SearchOutcome {
        guard let first = results.first else { return .noResults }
        switch query {
        case .barcode, .catalogueNumber:
            if results.count == 1 {
                return .result(AlbumSelection(masterID: first.masterID, releaseID: first.id))
            }
            return .pickAlbum(distinctMasters(results))
        case .words, .artistTitle:
            if results.count == 1 {
                return .result(AlbumSelection(masterID: first.id, releaseID: nil))
            }
            return .pickAlbum(results)
        }
    }

    /// Keeps the first release of each master. Releases without a master stay as their own entry.
    private static func distinctMasters(_ results: [SearchResult]) -> [SearchResult] {
        var seen = Set<Int>()
        return results.filter { result in
            guard let masterID = result.masterID else { return true }
            return seen.insert(masterID).inserted
        }
    }

    private static func clean(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func message(for error: DiscogsError) -> String {
        switch error {
        case .offline: "You are offline. Check your connection and try again."
        case .rateLimited: "Discogs is busy. Wait a minute and try again."
        default: "Discogs could not complete the search. Try again."
        }
    }
}
