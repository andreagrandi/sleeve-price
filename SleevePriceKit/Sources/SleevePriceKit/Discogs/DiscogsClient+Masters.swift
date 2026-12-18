import Foundation

extension DiscogsClient {
    /// Fetches the header details of a master release.
    public func master(id: Int) async throws(DiscogsError) -> Master {
        try await get("/masters/\(id)")
    }

    /// Fetches one page of a master's vinyl pressings, oldest first.
    public func versions(
        masterID: Int,
        filters: PressingFilters = PressingFilters(),
        page: Int = 1
    ) async throws(DiscogsError) -> PressingPage {
        var query = [
            URLQueryItem(name: "format", value: "Vinyl"),
            URLQueryItem(name: "sort", value: "released"),
            URLQueryItem(name: "sort_order", value: "asc"),
            URLQueryItem(name: "per_page", value: "50"),
            URLQueryItem(name: "page", value: String(page))
        ]
        if let country = filters.country {
            query.append(URLQueryItem(name: "country", value: country))
        }
        if let year = filters.year {
            query.append(URLQueryItem(name: "released", value: String(year)))
        }
        return try await get("/masters/\(masterID)/versions", query: query)
    }
}
