import Foundation

extension DiscogsClient {
    /// Searches the Discogs database and returns the first page of vinyl results.
    public func search(_ query: SearchQuery) async throws(DiscogsError) -> [SearchResult] {
        let page: SearchPage = try await get("/database/search", query: query.queryItems)
        return page.results
    }
}

private struct SearchPage: Decodable, Sendable {
    let results: [SearchResult]
}
