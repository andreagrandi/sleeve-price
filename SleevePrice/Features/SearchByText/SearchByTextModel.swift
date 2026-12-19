import Observation
import SleevePriceKit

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
            let outcome = SearchRouting.route(results: results, for: query)
            if outcome == .noResults {
                message = SearchFeedback.noResults
                return nil
            }
            return outcome
        } catch {
            message = SearchFeedback.message(for: error)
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

    #if DEBUG
    /// Raw text pasted in debug builds to try the OCR cleanup without a photo.
    var pastedText = ""

    /// Pasted lines all get the same height, so the cleanup keeps them in reading order.
    static let pastedLineHeight = 0.05

    /// Runs the pasted text through the same cleanup as OCR output.
    static func pastedWords(from text: String) -> [String] {
        let lines = text
            .split(whereSeparator: \.isNewline)
            .map { RecognizedLine(text: String($0), confidence: 1, height: pastedLineHeight) }
        return SearchWordCleaner.words(from: lines)
    }
    #endif

    private static func clean(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
