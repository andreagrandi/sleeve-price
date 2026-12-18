import Foundation

/// The lowest price, the copies for sale and the pressings with copies, over the stats loaded so far.
public struct PriceSummary: Hashable, Sendable {
    public let lowestPrice: Price
    public let copiesForSale: Int
    public let pressingsForSale: Int

    public init(lowestPrice: Price, copiesForSale: Int, pressingsForSale: Int) {
        self.lowestPrice = lowestPrice
        self.copiesForSale = copiesForSale
        self.pressingsForSale = pressingsForSale
    }

    /// Ignores blocked pressings and those with no copies or no price. Returns nil when nothing is for sale.
    /// All prices are expected in one currency, so the lowest is the smallest amount.
    public static func make(from stats: [PressingStats]) -> PriceSummary? {
        let forSale = stats.compactMap { stat -> (price: Price, count: Int)? in
            guard !stat.blockedFromSale, stat.forSaleCount > 0, let price = stat.lowestPrice else { return nil }
            return (price, stat.forSaleCount)
        }
        guard let lowest = forSale.map(\.price).min(by: { $0.amount < $1.amount }) else { return nil }
        return PriceSummary(
            lowestPrice: lowest,
            copiesForSale: forSale.reduce(0) { $0 + $1.count },
            pressingsForSale: forSale.count
        )
    }
}
