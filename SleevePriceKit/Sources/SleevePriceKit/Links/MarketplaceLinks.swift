import Foundation

/// Builds the Discogs marketplace pages the app opens. Nothing else may build these URLs.
public enum MarketplaceLinks {
    // The URL formats below are not documented by Discogs. They were checked in a browser on 2026-12-19 (#88).
    // Pressing: https://www.discogs.com/shop/list?release={id}
    // Master:   https://www.discogs.com/shop/list?master={id}&formatName=Vinyl
    // Both take mediaCondition, and shipsFrom or shipsFromRegions.
    // mediaCondition matches one grade per value and several values are OR-ed, so the minimum
    // condition is sent as every grade from Mint down to it.
    // The currency is left out on purpose: it filters listings by the seller's currency, and
    // the site already shows prices in the viewer's currency.
    // Ships-from takes marketplace names such as "United Kingdom", see ShipsFrom.

    /// The listings of one pressing.
    public static func pressing(releaseID: Int, settings: ListingSettings) -> URL {
        makeURL(fixedQuery: [URLQueryItem(name: "release", value: String(releaseID))], settings: settings)
    }

    /// The listings of every vinyl pressing of a master.
    public static func master(masterID: Int, settings: ListingSettings) -> URL {
        makeURL(
            fixedQuery: [
                URLQueryItem(name: "master", value: String(masterID)),
                URLQueryItem(name: "formatName", value: "Vinyl")
            ],
            settings: settings
        )
    }

    /// Parameter order is fixed: the page's own parameters, then the conditions, then ships from.
    /// A setting left at any adds no parameter.
    private static func makeURL(fixedQuery: [URLQueryItem], settings: ListingSettings) -> URL {
        var items = fixedQuery
        if let minimum = settings.minimumCondition,
           let last = MediaCondition.allCases.firstIndex(of: minimum) {
            for condition in MediaCondition.allCases[...last] {
                items.append(URLQueryItem(name: "mediaCondition", value: condition.discogsName))
            }
        }
        if let shipsFrom = settings.shipsFrom {
            let name = ShipsFrom.isRegion(shipsFrom) ? "shipsFromRegions" : "shipsFrom"
            items.append(URLQueryItem(name: name, value: shipsFrom))
        }

        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.discogs.com"
        components.path = "/shop/list"
        components.queryItems = items
        // URLComponents leaves "+" alone, and the server would read it as a space.
        components.percentEncodedQuery = components.percentEncodedQuery?
            .replacingOccurrences(of: "+", with: "%2B")
        return components.url!
    }
}
