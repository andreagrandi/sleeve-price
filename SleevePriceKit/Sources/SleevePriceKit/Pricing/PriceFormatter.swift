import Foundation

/// Formats a lowest price as "from €25", rounded up to whole units so the app never shows less than the real price.
public struct PriceFormatter: Sendable {
    private let locale: Locale

    public init(locale: Locale = .current) {
        self.locale = locale
    }

    public func fromPrice(_ price: Price) -> String {
        "from \(amount(price))"
    }

    public func amount(_ price: Price) -> String {
        var amount = price.amount
        var rounded = Decimal()
        NSDecimalRound(&rounded, &amount, 0, .up)

        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .currency
        formatter.currencyCode = price.currencyCode
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 0
        return formatter.string(from: rounded as NSDecimalNumber) ?? "\(rounded) \(price.currencyCode)"
    }
}
