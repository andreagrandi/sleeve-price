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

/// Decides where search results lead. Shared by every screen that runs a search.
enum SearchRouting {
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
}
