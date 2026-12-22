import Foundation
import SleevePriceKit
import SwiftUI
import Testing
@testable import SleevePrice

struct StatusContentTests {
    @Test func noResultsUsesTheNeutralTint() {
        let content = StatusContent.noResults
        #expect(content.systemImage == "magnifyingglass")
        #expect(content.title == "No matches on Discogs")
        #expect(content.message == "Check the spelling, or try fewer words.")
        #expect(content.tint == Color.sp.accentBright)
        #expect(content.identifier == "status.noResults")
        #expect(content.retryDelay == nil)
    }

    @Test func nothingForSaleUsesTheTagIcon() {
        let content = StatusContent.nothingForSale
        #expect(content.systemImage == "tag")
        #expect(content.title == "No vinyl copies for sale")
        #expect(content.message == "Nobody is selling a vinyl copy right now. You can still check past listings on Discogs.")
        #expect(content.identifier == "status.nothingForSale")
    }

    @Test func nothingForSaleSoFarAsksToScroll() {
        let content = StatusContent.nothingForSaleSoFar
        #expect(content.systemImage == StatusContent.nothingForSale.systemImage)
        #expect(content.tint == StatusContent.nothingForSale.tint)
        #expect(content.title == "No copies for sale so far")
        #expect(content.message == "Scroll down to check more pressings.")
        #expect(content.identifier == "status.nothingForSale")
    }

    @Test func offlineUsesTheErrorColourAndNoDelay() {
        let content = StatusContent.content(for: .offline)
        #expect(content.systemImage == "wifi.slash")
        #expect(content.title == "You're offline")
        #expect(content.message == "Check your connection and try again.")
        #expect(content.tint == Color.sp.error)
        #expect(content.identifier == "status.offline")
        #expect(content.retryDelay == nil)
    }

    @Test func rateLimitedUsesTheWarningColourAndAMinuteDelay() {
        let content = StatusContent.content(for: .rateLimited)
        #expect(content.systemImage == "hourglass")
        #expect(content.title == "Too many requests")
        #expect(content.message == "Discogs needs a short break. Try again in a minute.")
        #expect(content.tint == Color.sp.warning)
        #expect(content.identifier == "status.rateLimited")
        #expect(content.retryDelay == .seconds(60))
        #expect(content.guestMessage == "Discogs is busy. Sign in with your free Discogs account to keep searching, or try again in a minute.")
    }

    @Test func onlyAGuestAtTheRateLimitIsOfferedSignIn() {
        let rateLimited = StatusContent.content(for: .rateLimited)
        #expect(rateLimited.offersSignIn(username: nil))
        #expect(!rateLimited.offersSignIn(username: "example"))
        #expect(!StatusContent.content(for: .offline).offersSignIn(username: nil))
        #expect(!StatusContent.noResults.offersSignIn(username: nil))
    }

    @Test func offlineHasNoGuestMessage() {
        #expect(StatusContent.content(for: .offline).guestMessage == nil)
    }

    @Test(arguments: [
        DiscogsError.notFound, .server(status: 500), .unreadableResponse, .missingCredentials, .cancelled
    ])
    func otherErrorsShareTheGenericFailure(error: DiscogsError) {
        let content = StatusContent.content(for: error)
        #expect(content.systemImage == "exclamationmark.triangle")
        #expect(content.title == "Discogs didn't answer")
        #expect(content.message == "Something went wrong on Discogs. Try again.")
        #expect(content.tint == Color.sp.error)
        #expect(content.identifier == "status.failed")
        #expect(content.retryDelay == nil)
        #expect(content.guestMessage == nil)
    }

    @Test func gateStaysOpenWithoutADelay() {
        var gate = RetryGate(now: { Date(timeIntervalSince1970: 0) })
        gate.block(for: .content(for: .offline))
        #expect(gate.isOpen)
    }

    @Test func gateOpensWhenTheDelayHasPassed() {
        let clock = TestClock()
        var gate = RetryGate(now: { clock.date })
        #expect(gate.isOpen)
        gate.block(for: .content(for: .rateLimited))
        #expect(!gate.isOpen)
        clock.advance(by: 59)
        #expect(!gate.isOpen)
        clock.advance(by: 1)
        #expect(gate.isOpen)
    }

    @Test func resetOpensTheGate() {
        var gate = RetryGate(now: { Date(timeIntervalSince1970: 0) })
        gate.block(for: .content(for: .rateLimited))
        gate.reset()
        #expect(gate.isOpen)
    }
}
