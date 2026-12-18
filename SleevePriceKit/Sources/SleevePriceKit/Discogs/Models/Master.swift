import Foundation

/// The header details of a Discogs master release.
public struct Master: Hashable, Sendable, Decodable {
    public let id: Int
    public let artist: String?
    public let title: String
    public let year: Int?
    public let coverURL: URL?
    public let mainReleaseID: Int?

    public init(id: Int, artist: String?, title: String, year: Int?, coverURL: URL?, mainReleaseID: Int?) {
        self.id = id
        self.artist = artist
        self.title = title
        self.year = year
        self.coverURL = coverURL
        self.mainReleaseID = mainReleaseID
    }

    private struct Artist: Decodable {
        let name: String
    }

    private struct Image: Decodable {
        let type: String
        let uri: String?
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, year, artists, images
        case mainRelease = "main_release"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)

        let artists = try container.decodeIfPresent([Artist].self, forKey: .artists) ?? []
        artist = artists.first.map { ArtistName.removingDisambiguation($0.name) }

        let year = try container.decodeIfPresent(Int.self, forKey: .year)
        self.year = year == 0 ? nil : year

        let images = try container.decodeIfPresent([Image].self, forKey: .images) ?? []
        coverURL = images.first { $0.type == "primary" }?.uri.flatMap { URL(string: $0) }

        let mainRelease = try container.decodeIfPresent(Int.self, forKey: .mainRelease)
        mainReleaseID = mainRelease == 0 ? nil : mainRelease
    }
}
