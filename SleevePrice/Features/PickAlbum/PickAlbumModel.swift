import Foundation
import SleevePriceKit

/// What the Pick the album screen shows for the results it was given.
struct PickAlbumModel {
    struct Row: Equatable {
        let title: String
        let subtitle: String
        let caption: String?
        let thumbURL: URL?
        let source: ResultSource
    }

    let rows: [Row]

    /// `code` is the code the search used, so a tapped release opens as the scanned pressing.
    init(results: [SearchResult], code: ScannedCode? = nil) {
        rows = results.map { Self.row(for: $0, code: code) }
    }

    var countLine: String {
        rows.count == 1
            ? String(localized: "1 match found on Discogs. Tap a release to check prices.")
            : String(localized: "\(rows.count) matches found on Discogs. Tap a release to check prices.")
    }

    private static func row(for result: SearchResult, code: ScannedCode?) -> Row {
        let subtitle = [result.artist, result.year.map(String.init)]
            .compactMap { $0 }
            .joined(separator: " · ")
        let source: ResultSource = result.type == "master"
            ? .master(id: result.id, album: result)
            : .scannedRelease(release: result, code: code)
        // Every search filters on vinyl, so the word adds nothing to the caption.
        let formats = result.formats.filter { $0 != "Vinyl" }
        return Row(
            title: result.title,
            subtitle: subtitle,
            caption: formats.isEmpty ? nil : formats.joined(separator: ", "),
            thumbURL: result.thumbURL,
            source: source
        )
    }
}
