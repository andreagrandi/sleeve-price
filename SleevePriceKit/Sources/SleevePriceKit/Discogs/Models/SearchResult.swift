import Foundation

/// One hit from the Discogs database search, either a master or a single release.
public struct SearchResult: Hashable, Sendable, Decodable {
    public let id: Int
    public let type: String
    public let masterID: Int?
    public let artist: String?
    public let title: String
    public let year: Int?
    public let thumbURL: URL?
    public let coverURL: URL?
    public let formats: [String]
    public let labels: [String]
    public let catalogueNumber: String?
    public let country: String?

    public init(
        id: Int,
        type: String,
        masterID: Int?,
        artist: String?,
        title: String,
        year: Int?,
        thumbURL: URL?,
        coverURL: URL?,
        formats: [String],
        labels: [String],
        catalogueNumber: String?,
        country: String?
    ) {
        self.id = id
        self.type = type
        self.masterID = masterID
        self.artist = artist
        self.title = title
        self.year = year
        self.thumbURL = thumbURL
        self.coverURL = coverURL
        self.formats = formats
        self.labels = labels
        self.catalogueNumber = catalogueNumber
        self.country = country
    }

    private enum CodingKeys: String, CodingKey {
        case id, type, title, year, thumb, format, label, country
        case masterID = "master_id"
        case coverImage = "cover_image"
        case catalogueNumber = "catno"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        type = try container.decode(String.self, forKey: .type)

        let masterID = try container.decodeIfPresent(Int.self, forKey: .masterID)
        self.masterID = masterID == 0 ? nil : masterID

        let fullTitle = try container.decode(String.self, forKey: .title)
        (artist, title) = Self.split(fullTitle)

        let yearText = try container.decodeIfPresent(String.self, forKey: .year)
        year = yearText.flatMap { Int($0) }.flatMap { $0 > 0 ? $0 : nil }

        thumbURL = Self.url(try container.decodeIfPresent(String.self, forKey: .thumb))
        coverURL = Self.url(try container.decodeIfPresent(String.self, forKey: .coverImage))
        formats = try container.decodeIfPresent([String].self, forKey: .format) ?? []

        // Discogs repeats a label once per release in the group.
        var seen = Set<String>()
        labels = (try container.decodeIfPresent([String].self, forKey: .label) ?? []).filter { seen.insert($0).inserted }

        catalogueNumber = Self.nonEmpty(try container.decodeIfPresent(String.self, forKey: .catalogueNumber))
        country = Self.nonEmpty(try container.decodeIfPresent(String.self, forKey: .country))
    }

    /// Splits on the first " - ". Without a separator the artist is nil and the whole string is the title.
    private static func split(_ fullTitle: String) -> (artist: String?, title: String) {
        guard let range = fullTitle.range(of: " - ") else { return (nil, fullTitle) }
        let artist = ArtistName.removingDisambiguation(String(fullTitle[..<range.lowerBound]))
        return (artist, String(fullTitle[range.upperBound...]))
    }

    private static func nonEmpty(_ text: String?) -> String? {
        guard let text, !text.isEmpty else { return nil }
        return text
    }

    private static func url(_ text: String?) -> URL? {
        nonEmpty(text).flatMap { URL(string: $0) }
    }
}
