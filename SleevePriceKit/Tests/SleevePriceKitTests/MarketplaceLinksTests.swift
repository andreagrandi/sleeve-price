import Testing
@testable import SleevePriceKit

struct MarketplaceLinksTests {
    private let allSettings = ListingSettings(currency: .gbp, minimumCondition: .veryGoodPlus, shipsFrom: "Germany")
    private let grades = "mediaCondition=Mint%20(M)&mediaCondition=Near%20Mint%20(NM%20or%20M-)"
        + "&mediaCondition=Very%20Good%20Plus%20(VG%2B)"

    @Test func pressingURLWithAllSettings() {
        let url = MarketplaceLinks.pressing(releaseID: 377554, settings: allSettings)
        #expect(url.absoluteString == "https://www.discogs.com/shop/list?release=377554&\(grades)&shipsFrom=Germany")
    }

    @Test func masterURLWithAllSettingsListsVinylPressings() {
        let url = MarketplaceLinks.master(masterID: 24212, settings: allSettings)
        #expect(url.absoluteString
            == "https://www.discogs.com/shop/list?master=24212&formatName=Vinyl&\(grades)&shipsFrom=Germany")
    }

    @Test func settingsLeftAtAnyAddNoParameter() {
        let defaults = ListingSettings()
        #expect(MarketplaceLinks.pressing(releaseID: 1, settings: defaults).absoluteString
            == "https://www.discogs.com/shop/list?release=1")
        #expect(MarketplaceLinks.master(masterID: 2, settings: defaults).absoluteString
            == "https://www.discogs.com/shop/list?master=2&formatName=Vinyl")
    }

    @Test func minimumMintSendsOneGrade() {
        let url = MarketplaceLinks.pressing(releaseID: 1, settings: ListingSettings(minimumCondition: .mint))
        #expect(url.absoluteString == "https://www.discogs.com/shop/list?release=1&mediaCondition=Mint%20(M)")
    }

    @Test func minimumVeryGoodPlusSendsMintNearMintAndVeryGoodPlusInOrder() {
        let url = MarketplaceLinks.pressing(releaseID: 1, settings: ListingSettings(minimumCondition: .veryGoodPlus))
        #expect(url.absoluteString == "https://www.discogs.com/shop/list?release=1&\(grades)")
    }

    @Test func aRegionUsesShipsFromRegions() {
        let settings = ListingSettings(shipsFrom: "European Union")
        let url = MarketplaceLinks.pressing(releaseID: 1, settings: settings)
        #expect(url.absoluteString == "https://www.discogs.com/shop/list?release=1&shipsFromRegions=European%20Union")
    }

    @Test func aCountryUsesShipsFrom() {
        let settings = ListingSettings(shipsFrom: "United Kingdom")
        let url = MarketplaceLinks.pressing(releaseID: 1, settings: settings)
        #expect(url.absoluteString == "https://www.discogs.com/shop/list?release=1&shipsFrom=United%20Kingdom")
    }

    @Test func theCurrencyIsNeverSent() {
        let pressing = MarketplaceLinks.pressing(releaseID: 1, settings: allSettings)
        let master = MarketplaceLinks.master(masterID: 2, settings: allSettings)
        #expect(!pressing.absoluteString.contains("currency"))
        #expect(!master.absoluteString.contains("currency"))
    }

    @Test func plusSignAndSpacesAreEncodedSoTheServerDoesNotReadAPlusAsASpace() {
        let settings = ListingSettings(minimumCondition: .veryGoodPlus, shipsFrom: "New Zealand")
        let query = MarketplaceLinks.pressing(releaseID: 1, settings: settings).query(percentEncoded: true) ?? ""
        #expect(query.contains("mediaCondition=Near%20Mint%20(NM%20or%20M-)"))
        #expect(query.contains("shipsFrom=New%20Zealand"))
        #expect(query.contains("%2B"))
        #expect(!query.contains("+"))
    }
}
