import Foundation

/// Builds the Discogs marketplace pages the app opens. Nothing else may build these URLs.
public enum MarketplaceLinks {
    // The URL formats below are not documented by Discogs and are unverified.
    // The browser check is tracked in #88.
    // Pressing: https://www.discogs.com/sell/release/{id}
    // Master:   https://www.discogs.com/sell/list?master_id={id}&format=Vinyl
    // Both take the query parameters condition, ships_from and currency.

    /// The listings of one pressing.
    public static func pressing(releaseID: Int, settings: ListingSettings) -> URL {
        makeURL(path: "/sell/release/\(releaseID)", fixedQuery: [], settings: settings)
    }

    /// The listings of every vinyl pressing of a master.
    public static func master(masterID: Int, settings: ListingSettings) -> URL {
        makeURL(
            path: "/sell/list",
            fixedQuery: [
                URLQueryItem(name: "master_id", value: String(masterID)),
                URLQueryItem(name: "format", value: "Vinyl")
            ],
            settings: settings
        )
    }

    /// Parameter order is fixed: the page's own parameters, then condition, ships_from and currency.
    /// A setting left at any adds no parameter. The currency is always set.
    private static func makeURL(path: String, fixedQuery: [URLQueryItem], settings: ListingSettings) -> URL {
        var items = fixedQuery
        if let condition = settings.minimumCondition {
            items.append(URLQueryItem(name: "condition", value: condition.discogsName))
        }
        if let shipsFrom = settings.shipsFrom {
            items.append(URLQueryItem(name: "ships_from", value: shipsFrom))
        }
        items.append(URLQueryItem(name: "currency", value: settings.currency.rawValue))

        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.discogs.com"
        components.path = path
        components.queryItems = items
        // URLComponents leaves "+" alone, and the server would read it as a space.
        components.percentEncodedQuery = components.percentEncodedQuery?
            .replacingOccurrences(of: "+", with: "%2B")
        return components.url!
    }
}
