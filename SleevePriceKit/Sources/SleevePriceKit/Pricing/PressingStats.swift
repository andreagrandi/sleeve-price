import Foundation

/// A price with the currency code Discogs returned it in.
public struct Price: Hashable, Sendable {
    public let amount: Decimal
    public let currencyCode: String

    public init(amount: Decimal, currencyCode: String) {
        self.amount = amount
        self.currencyCode = currencyCode
    }
}

/// The marketplace numbers for one release. A missing lowest price means nothing is for sale.
public struct PressingStats: Hashable, Sendable {
    public let lowestPrice: Price?
    public let forSaleCount: Int
    public let blockedFromSale: Bool

    public init(lowestPrice: Price?, forSaleCount: Int, blockedFromSale: Bool) {
        self.lowestPrice = lowestPrice
        self.forSaleCount = forSaleCount
        self.blockedFromSale = blockedFromSale
    }

    private struct Body: Decodable {
        struct LowestPrice: Decodable {
            let value: String
            let currency: String
        }

        let lowest_price: LowestPrice?
        let num_for_sale: Int?
        let blocked_from_sale: Bool?
    }

    /// Decodes a stats response. The price number is read as text because JSONDecoder reads a Decimal through Double.
    static func decode(from data: Data) throws -> PressingStats {
        guard var text = String(data: data, encoding: .utf8) else {
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Body is not UTF-8"))
        }
        text = text.replacingOccurrences(
            of: #"("value"\s*:\s*)(-?[0-9][0-9.eE+-]*)"#,
            with: #"$1"$2""#,
            options: .regularExpression
        )
        let body = try JSONDecoder().decode(Body.self, from: Data(text.utf8))

        var price: Price?
        if let lowest = body.lowest_price {
            guard let amount = Decimal(string: lowest.value, locale: nil) else {
                throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Invalid price"))
            }
            price = Price(amount: amount, currencyCode: lowest.currency)
        }
        // Discogs sends null instead of 0 for releases blocked from sale.
        return PressingStats(
            lowestPrice: price,
            forSaleCount: body.num_for_sale ?? 0,
            blockedFromSale: body.blocked_from_sale ?? false
        )
    }
}
