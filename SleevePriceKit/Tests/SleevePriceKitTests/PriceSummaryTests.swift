import Foundation
import Testing
@testable import SleevePriceKit

struct PriceSummaryTests {
    private func stats(_ amount: Decimal?, count: Int, blocked: Bool = false) -> PressingStats {
        PressingStats(
            lowestPrice: amount.map { Price(amount: $0, currencyCode: "EUR") },
            forSaleCount: count,
            blockedFromSale: blocked
        )
    }

    @Test func summaryHasLowestPriceTotalCopiesAndPressingCount() {
        let summary = PriceSummary.make(from: [stats(31, count: 3), stats(25, count: 5), stats(40, count: 6)])
        #expect(summary?.lowestPrice.amount == 25)
        #expect(summary?.copiesForSale == 14)
        #expect(summary?.pressingsForSale == 3)
    }

    @Test func blockedAndEmptyPressingsDoNotAffectTheSummary() {
        let summary = PriceSummary.make(from: [
            stats(1, count: 4, blocked: true),
            stats(nil, count: 0),
            stats(2, count: 0),
            stats(30, count: 2)
        ])
        #expect(summary?.lowestPrice.amount == 30)
        #expect(summary?.copiesForSale == 2)
        #expect(summary?.pressingsForSale == 1)
    }

    @Test func nothingForSaleGivesNoSummary() {
        #expect(PriceSummary.make(from: []) == nil)
        #expect(PriceSummary.make(from: [stats(nil, count: 0), stats(5, count: 1, blocked: true)]) == nil)
    }
}
