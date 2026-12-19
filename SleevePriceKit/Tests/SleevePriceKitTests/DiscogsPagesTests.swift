import Testing
@testable import SleevePriceKit

struct DiscogsPagesTests {
    @Test func masterPageURL() {
        #expect(DiscogsPages.masterPage(masterID: 24212).absoluteString == "https://www.discogs.com/master/24212")
    }

    @Test func releasePageURL() {
        #expect(DiscogsPages.releasePage(releaseID: 377554).absoluteString == "https://www.discogs.com/release/377554")
    }
}
