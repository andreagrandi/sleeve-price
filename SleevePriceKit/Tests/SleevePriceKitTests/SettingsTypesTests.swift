import Testing
@testable import SleevePriceKit

struct SettingsTypesTests {
    @Test func currencyListMatchesTheCodesDiscogsDocumentsForCurrAbbr() {
        let documented = ["USD", "GBP", "EUR", "CAD", "AUD", "JPY", "CHF", "MXN", "BRL", "NZD", "SEK", "ZAR"]
        #expect(Currency.allCases.map(\.rawValue) == documented)
    }

    @Test func currencyDisplayNameShowsTheSymbol() {
        #expect(Currency.eur.displayName == "EUR (€)")
        #expect(Currency.gbp.displayName == "GBP (£)")
    }

    @Test func conditionsAreTheDiscogsGradesBestFirst() {
        #expect(MediaCondition.allCases.map(\.shortCode) == ["M", "NM", "VG+", "VG", "G+", "G", "F", "P"])
        #expect(MediaCondition.nearMint.discogsName == "Near Mint (NM or M-)")
    }

    @Test func listingSettingsDefaultToEuroAndNoLimits() {
        let settings = ListingSettings()
        #expect(settings.currency == .eur)
        #expect(settings.minimumCondition == nil)
        #expect(settings.shipsFrom == nil)
    }

    @Test func countryNamesAreSortedAndIncludeUKAndUS() {
        let names = CountryFlag.countryNames
        #expect(names == names.sorted())
        #expect(names.contains("UK"))
        #expect(names.contains("US"))
    }
}
