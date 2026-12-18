import Foundation

/// Optional narrowing of a master's pressings. Unset values are not sent.
public struct PressingFilters: Hashable, Sendable {
    public var country: String?
    public var year: Int?

    public init(country: String? = nil, year: Int? = nil) {
        self.country = country
        self.year = year
    }
}

/// One page of pressings plus the filter values Discogs reports for the whole master.
public struct PressingPage: Hashable, Sendable, Decodable {
    public let pressings: [Pressing]
    public let nextPage: Int?
    public let availableCountries: [String]
    public let availableYears: [Int]

    public init(pressings: [Pressing], nextPage: Int?, availableCountries: [String], availableYears: [Int]) {
        self.pressings = pressings
        self.nextPage = nextPage
        self.availableCountries = availableCountries
        self.availableYears = availableYears
    }

    private struct Pagination: Decodable {
        struct URLs: Decodable {
            let next: String?
        }
        let urls: URLs?
    }

    private struct Filters: Decodable {
        struct Available: Decodable {
            let country: [String: Int]?
            let released: [String: Int]?
        }
        let available: Available?
    }

    private enum CodingKeys: String, CodingKey {
        case versions, pagination, filters
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        pressings = try container.decodeIfPresent([Pressing].self, forKey: .versions) ?? []

        let pagination = try container.decodeIfPresent(Pagination.self, forKey: .pagination)
        nextPage = pagination?.urls?.next
            .flatMap { URLComponents(string: $0)?.queryItems?.first { $0.name == "page" }?.value }
            .flatMap { Int($0) }

        // Most pressings first, then alphabetical, so the order does not depend on dictionary hashing.
        let available = try container.decodeIfPresent(Filters.self, forKey: .filters)?.available
        availableCountries = (available?.country ?? [:])
            .sorted { ($0.value, $1.key) > ($1.value, $0.key) }
            .map(\.key)
        availableYears = (available?.released ?? [:]).keys.compactMap { Int($0) }.sorted()
    }
}
