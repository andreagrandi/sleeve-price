import Foundation

enum ArtistName {
    /// Removes the trailing disambiguation number Discogs adds, so "Nirvana (2)" becomes "Nirvana".
    static func removingDisambiguation(_ name: String) -> String {
        guard let range = name.range(of: #" \(\d+\)$"#, options: .regularExpression) else { return name }
        return String(name[..<range.lowerBound])
    }
}
