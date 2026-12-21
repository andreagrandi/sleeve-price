import SleevePriceKit

/// The barcode or catalogue number a pressing was found with.
enum ScannedCode: Hashable {
    case barcode(String)
    case catalogueNumber(String)
}

/// What a result screen shows.
enum ResultSource: Hashable {
    /// The search result fills the header. It is nil when only the ID is known.
    case master(id: Int, album: SearchResult?)
    /// A pressing found by code. It is listed first, and its master supplies the other pressings.
    case scannedRelease(release: SearchResult, code: ScannedCode?)
}

/// Where a finished search sends the user.
enum SearchOutcome: Equatable {
    case noResults
    case pickAlbum([SearchResult], code: ScannedCode?)
    case result(ResultSource)
}

/// Decides where search results lead. Shared by every screen that runs a search.
enum SearchRouting {
    static func route(results: [SearchResult], for query: SearchQuery) -> SearchOutcome {
        guard let first = results.first else { return .noResults }
        switch query {
        case .barcode, .catalogueNumber:
            let code = ScannedCode(query)
            if results.count == 1 {
                return .result(.scannedRelease(release: first, code: code))
            }
            return .pickAlbum(distinctMasters(results), code: code)
        case .words, .artistTitle:
            if results.count == 1 {
                return .result(.master(id: first.id, album: first))
            }
            return .pickAlbum(results, code: nil)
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

extension ScannedCode {
    /// Nil for searches that did not use a code.
    init?(_ query: SearchQuery) {
        switch query {
        case .barcode(let value): self = .barcode(value)
        case .catalogueNumber(let value): self = .catalogueNumber(value)
        case .words, .artistTitle: return nil
        }
    }
}
