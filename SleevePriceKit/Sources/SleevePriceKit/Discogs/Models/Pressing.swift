import Foundation

/// One vinyl release of a master, as listed by the versions endpoint.
public struct Pressing: Hashable, Sendable, Decodable {
    public let releaseID: Int
    public let title: String
    public let country: String?
    public let year: Int?
    public let label: String?
    public let catalogueNumber: String?
    public let formatDescription: String
    public let thumbURL: URL?

    public init(
        releaseID: Int,
        title: String,
        country: String?,
        year: Int?,
        label: String?,
        catalogueNumber: String?,
        formatDescription: String,
        thumbURL: URL?
    ) {
        self.releaseID = releaseID
        self.title = title
        self.country = country
        self.year = year
        self.label = label
        self.catalogueNumber = catalogueNumber
        self.formatDescription = formatDescription
        self.thumbURL = thumbURL
    }

    private enum CodingKeys: String, CodingKey {
        case title, country, label, released, thumb
        case releaseID = "id"
        case catalogueNumber = "catno"
        case formatDescription = "format"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        releaseID = try container.decode(Int.self, forKey: .releaseID)
        title = try container.decode(String.self, forKey: .title)
        country = Self.nonEmpty(try container.decodeIfPresent(String.self, forKey: .country))
        label = Self.nonEmpty(try container.decodeIfPresent(String.self, forKey: .label))
        catalogueNumber = Self.nonEmpty(try container.decodeIfPresent(String.self, forKey: .catalogueNumber))
        formatDescription = try container.decodeIfPresent(String.self, forKey: .formatDescription) ?? ""
        thumbURL = Self.nonEmpty(try container.decodeIfPresent(String.self, forKey: .thumb)).flatMap { URL(string: $0) }

        // "released" is a year, a full date such as "1970-03-06", or empty. Only the year is kept.
        let released = try container.decodeIfPresent(String.self, forKey: .released) ?? ""
        year = Int(released.prefix(4)).flatMap { $0 > 0 ? $0 : nil }
    }

    private static func nonEmpty(_ text: String?) -> String? {
        guard let text, !text.isEmpty else { return nil }
        return text
    }
}
