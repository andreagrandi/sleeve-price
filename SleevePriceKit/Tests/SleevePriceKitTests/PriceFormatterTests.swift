import Foundation
import Testing
@testable import SleevePriceKit

struct PriceFormatterTests {
    private let formatter = PriceFormatter(locale: Locale(identifier: "en_US"))

    @Test func roundsEuroUpToWholeUnits() {
        let price = Price(amount: Decimal(string: "24.10")!, currencyCode: "EUR")
        #expect(formatter.fromPrice(price) == "from €25")
    }

    @Test func formatsDollars() {
        #expect(formatter.fromPrice(Price(amount: 30, currencyCode: "USD")) == "from $30")
    }

    @Test func wholeAmountIsNotRoundedUp() {
        let price = Price(amount: Decimal(string: "30.00")!, currencyCode: "USD")
        #expect(formatter.fromPrice(price) == "from $30")
    }

    @Test func tinyFractionRoundsUp() {
        let price = Price(amount: Decimal(string: "3.01")!, currencyCode: "EUR")
        #expect(formatter.fromPrice(price) == "from €4")
    }
}

struct CountryFlagTests {
    @Test func mapsDiscogsNamesToFlags() {
        #expect(CountryFlag.emoji(for: "UK") == "🇬🇧")
        #expect(CountryFlag.emoji(for: "US") == "🇺🇸")
        #expect(CountryFlag.emoji(for: "Germany") == "🇩🇪")
        #expect(CountryFlag.emoji(for: "Netherlands") == "🇳🇱")
    }

    @Test func regionsAndUnknownNamesHaveNoFlag() {
        for name in ["Europe", "UK & Europe", "Worldwide", "Unknown", "Atlantis"] {
            #expect(CountryFlag.emoji(for: name) == nil)
        }
        #expect(CountryFlag.emoji(for: nil) == nil)
    }
}
