import Observation
import SleevePriceKit

/// What the confirm screen starts from. The photo is nil when the words did not come from the camera.
struct ConfirmSearchInput: Hashable {
    var words: [String]
    var barcode: String?
    var photo: CapturedPhoto?
}

/// Holds the editable word chips and runs the search from them.
@Observable
@MainActor
final class ConfirmSearchModel {
    typealias Search = SearchByTextModel.Search

    private(set) var chips: [String]
    let barcode: String?
    let photo: CapturedPhoto?
    private(set) var isSearching = false
    private(set) var message: String?

    private let search: Search

    init(input: ConfirmSearchInput, search: @escaping Search) {
        chips = input.words
        barcode = input.barcode
        photo = input.photo
        self.search = search
    }

    /// The barcode is shown only when one was read.
    var barcodeBadgeTitle: String? {
        barcode.map { "Barcode found · \($0)" }
    }

    var canSearch: Bool {
        !chips.isEmpty
    }

    var query: SearchQuery? {
        canSearch ? .words(chips) : nil
    }

    /// Adds one chip for each comma-separated part. Empty parts are ignored.
    func addRefinement(_ text: String) {
        let parts = text.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        chips.append(contentsOf: parts.filter { !$0.isEmpty })
    }

    /// An empty edit removes the chip.
    func commitEdit(at index: Int, text: String) {
        guard chips.indices.contains(index) else { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            chips.remove(at: index)
        } else {
            chips[index] = trimmed
        }
    }

    func removeChip(at index: Int) {
        guard chips.indices.contains(index) else { return }
        chips.remove(at: index)
    }

    /// Runs the search and returns where to go next. Returns nil when nothing should happen.
    func submit() async -> SearchOutcome? {
        guard !isSearching, let query else { return nil }
        isSearching = true
        message = nil
        defer { isSearching = false }
        do {
            let outcome = SearchRouting.route(results: try await search(query), for: query)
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
}
