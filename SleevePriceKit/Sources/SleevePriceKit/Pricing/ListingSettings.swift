import Foundation

/// The user's choices that shape stats requests and the links to Discogs listings.
public struct ListingSettings: Hashable, Sendable {
    public var currency: Currency
    /// Nil means any condition.
    public var minimumCondition: MediaCondition?
    /// A Discogs country name. Nil means any location.
    public var shipsFrom: String?

    public init(currency: Currency = .eur, minimumCondition: MediaCondition? = nil, shipsFrom: String? = nil) {
        self.currency = currency
        self.minimumCondition = minimumCondition
        self.shipsFrom = shipsFrom
    }
}
