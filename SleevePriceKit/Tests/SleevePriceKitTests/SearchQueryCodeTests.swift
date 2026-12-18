import Testing
@testable import SleevePriceKit

struct SearchQueryCodeTests {
    @Test func eightTwelveAndThirteenDigitsAreBarcodes() {
        #expect(SearchQuery.code("12345678") == .barcode("12345678"))
        #expect(SearchQuery.code("602438310364") == .barcode("602438310364"))
        #expect(SearchQuery.code("5099969944523") == .barcode("5099969944523"))
    }

    @Test func spacesAreIgnoredWhenCountingDigits() {
        #expect(SearchQuery.code(" 6024 3831 0364 ") == .barcode("602438310364"))
        #expect(SearchQuery.code("5 099969 944523") == .barcode("5099969944523"))
    }

    @Test func otherDigitLengthsAreCatalogueNumbers() {
        #expect(SearchQuery.code("1234567890") == .catalogueNumber("1234567890"))
    }

    @Test func lettersMakeACatalogueNumberAndKeepInnerSpaces() {
        #expect(SearchQuery.code("  PCS 7096 ") == .catalogueNumber("PCS 7096"))
    }

    @Test func emptyInputGivesNoQuery() {
        #expect(SearchQuery.code("") == nil)
        #expect(SearchQuery.code("   ") == nil)
    }

    @Test func artistAndTitleAreSentAsMasterSearchOnVinyl() {
        let items = SearchQuery.artistTitle(artist: "The Beatles", title: "Let It Be").queryItems
        #expect(items.contains { $0.name == "artist" && $0.value == "The Beatles" })
        #expect(items.contains { $0.name == "release_title" && $0.value == "Let It Be" })
        #expect(items.contains { $0.name == "type" && $0.value == "master" })
        #expect(items.contains { $0.name == "format" && $0.value == "Vinyl" })
    }
}
