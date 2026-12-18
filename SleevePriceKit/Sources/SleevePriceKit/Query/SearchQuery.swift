import Foundation

/// The four ways the app asks Discogs for a record.
public enum SearchQuery: Hashable, Sendable {
    case words([String])
    case artistTitle(artist: String?, title: String?)
    case barcode(String)
    case catalogueNumber(String)

    /// Words and artist-title searches look for masters. Barcodes and catalogue numbers identify a pressing.
    var queryItems: [URLQueryItem] {
        var items: [URLQueryItem]
        switch self {
        case .words(let words):
            items = [
                URLQueryItem(name: "q", value: words.joined(separator: " ")),
                URLQueryItem(name: "type", value: "master")
            ]
        case .artistTitle(let artist, let title):
            items = []
            if let artist { items.append(URLQueryItem(name: "artist", value: artist)) }
            if let title { items.append(URLQueryItem(name: "release_title", value: title)) }
            items.append(URLQueryItem(name: "type", value: "master"))
        case .barcode(let barcode):
            items = [
                URLQueryItem(name: "barcode", value: barcode),
                URLQueryItem(name: "type", value: "release")
            ]
        case .catalogueNumber(let catalogueNumber):
            items = [
                URLQueryItem(name: "catno", value: catalogueNumber),
                URLQueryItem(name: "type", value: "release")
            ]
        }
        items.append(URLQueryItem(name: "format", value: "Vinyl"))
        items.append(URLQueryItem(name: "per_page", value: "25"))
        return items
    }
}
