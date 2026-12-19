import SleevePriceKit

/// The inline messages every search screen shows when a search finds nothing or fails.
enum SearchFeedback {
    static let noResults = "No records found on Discogs. Check the spelling or try fewer words."

    static func message(for error: DiscogsError) -> String {
        switch error {
        case .offline: "You are offline. Check your connection and try again."
        case .rateLimited: "Discogs is busy. Wait a minute and try again."
        default: "Discogs could not complete the search. Try again."
        }
    }
}
