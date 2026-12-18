import Foundation

extension DiscogsClient {
    /// Fetches the lowest price and the number of copies for sale of a release.
    public func stats(releaseID: Int, currency: Currency) async throws(DiscogsError) -> PressingStats {
        let body = try await data(
            for: "/marketplace/stats/\(releaseID)",
            query: [URLQueryItem(name: "curr_abbr", value: currency.rawValue)]
        )
        do {
            return try PressingStats.decode(from: body)
        } catch {
            throw .unreadableResponse
        }
    }
}
