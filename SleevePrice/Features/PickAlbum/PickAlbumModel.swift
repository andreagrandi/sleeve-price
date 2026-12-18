import Foundation
import SleevePriceKit

/// What the Pick the album screen shows for the results it was given.
struct PickAlbumModel {
    struct Row: Equatable {
        let title: String
        let subtitle: String
        let caption: String?
        let thumbURL: URL?
        let selection: AlbumSelection
    }

    let rows: [Row]

    init(results: [SearchResult]) {
        rows = results.map(Self.row)
    }

    var countLine: String {
        let matches = rows.count == 1 ? "1 match" : "\(rows.count) matches"
        return "\(matches) found on Discogs. Tap a release to check prices."
    }

    private static func row(for result: SearchResult) -> Row {
        let subtitle = [result.artist, result.year.map(String.init)]
            .compactMap { $0 }
            .joined(separator: " · ")
        let selection = result.type == "master"
            ? AlbumSelection(masterID: result.id, releaseID: nil)
            : AlbumSelection(masterID: result.masterID, releaseID: result.id)
        // Every search filters on vinyl, so the word adds nothing to the caption.
        let formats = result.formats.filter { $0 != "Vinyl" }
        return Row(
            title: result.title,
            subtitle: subtitle,
            caption: formats.isEmpty ? nil : formats.joined(separator: ", "),
            thumbURL: result.thumbURL,
            selection: selection
        )
    }
}
