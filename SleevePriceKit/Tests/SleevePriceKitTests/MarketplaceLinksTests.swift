import Testing
@testable import SleevePriceKit

struct MarketplaceLinksTests {
    private let allSettings = ListingSettings(currency: .gbp, minimumCondition: .veryGoodPlus, shipsFrom: "Germany")

    @Test func pressingURLWithAllSettings() {
        let url = MarketplaceLinks.pressing(releaseID: 377554, settings: allSettings)
        #expect(url.absoluteString == "https://www.discogs.com/sell/release/377554"
            + "?condition=Very%20Good%20Plus%20(VG%2B)&ships_from=Germany&currency=GBP")
    }

    @Test func masterURLListsVinylPressings() {
        let url = MarketplaceLinks.master(masterID: 24212, settings: allSettings)
        #expect(url.absoluteString == "https://www.discogs.com/sell/list?master_id=24212&format=Vinyl"
            + "&condition=Very%20Good%20Plus%20(VG%2B)&ships_from=Germany&currency=GBP")
    }

    @Test func settingsLeftAtAnyAddNoParameter() {
        let defaults = ListingSettings()
        #expect(MarketplaceLinks.pressing(releaseID: 1, settings: defaults).absoluteString
            == "https://www.discogs.com/sell/release/1?currency=EUR")
        #expect(MarketplaceLinks.master(masterID: 2, settings: defaults).absoluteString
            == "https://www.discogs.com/sell/list?master_id=2&format=Vinyl&currency=EUR")
        let conditionOnly = ListingSettings(minimumCondition: .mint)
        #expect(MarketplaceLinks.pressing(releaseID: 1, settings: conditionOnly).absoluteString
            == "https://www.discogs.com/sell/release/1?condition=Mint%20(M)&currency=EUR")
    }

    @Test func plusSignAndSpacesAreEncodedSoTheServerDoesNotReadAPlusAsASpace() {
        let settings = ListingSettings(minimumCondition: .nearMint, shipsFrom: "New Zealand")
        let query = MarketplaceLinks.pressing(releaseID: 1, settings: settings).query(percentEncoded: true) ?? ""
        #expect(query.contains("condition=Near%20Mint%20(NM%20or%20M-)"))
        #expect(query.contains("ships_from=New%20Zealand"))
        let plus = MarketplaceLinks.pressing(
            releaseID: 1, settings: ListingSettings(minimumCondition: .veryGoodPlus)
        ).query(percentEncoded: true) ?? ""
        #expect(plus.contains("%2B"))
        #expect(!plus.contains("+"))
    }
}
