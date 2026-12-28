import SleevePriceKit
import SwiftUI

/// The icon, copy and colour of one error or empty state, shared by every screen that shows it.
struct StatusContent: Equatable {
    let systemImage: String
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    let tint: Color
    /// Accessibility identifier of the title.
    let identifier: String
    /// How long "Try again" stays disabled after this state appears.
    var retryDelay: Duration?
    /// The message for someone without a Discogs account. When set, the state offers sign-in.
    var guestMessage: LocalizedStringResource?

    /// True when this state asks the person with this username, or nobody, to sign in.
    func offersSignIn(username: String?) -> Bool {
        guestMessage != nil && username == nil
    }

    static let noResults = StatusContent(
        systemImage: "magnifyingglass",
        title: "No matches on Discogs",
        message: "Check the spelling, or try fewer words.",
        tint: Color.sp.accentBright,
        identifier: "status.noResults"
    )

    static let nothingForSale = StatusContent(
        systemImage: "tag",
        title: "No vinyl copies for sale",
        message: "Nobody is selling a vinyl copy right now. You can still check past listings on Discogs.",
        tint: Color.sp.accentBright,
        identifier: "status.nothingForSale"
    )

    /// Nothing for sale among the pressings checked so far.
    static let nothingForSaleSoFar = StatusContent(
        systemImage: nothingForSale.systemImage,
        title: "No copies for sale so far",
        message: "Scroll down to check more pressings.",
        tint: nothingForSale.tint,
        identifier: nothingForSale.identifier
    )

    static func content(for error: DiscogsError) -> StatusContent {
        switch error {
        case .offline:
            StatusContent(
                systemImage: "wifi.slash",
                title: "You're offline",
                message: "Check your connection and try again.",
                tint: Color.sp.error,
                identifier: "status.offline"
            )
        case .rateLimited:
            StatusContent(
                systemImage: "hourglass",
                title: "Too many requests",
                message: "Discogs needs a short break. Try again in a minute.",
                tint: Color.sp.warning,
                identifier: "status.rateLimited",
                retryDelay: .seconds(60),
                guestMessage: "Discogs is busy. Sign in with your free Discogs account to keep searching, or try again in a minute."
            )
        default:
            StatusContent(
                systemImage: "exclamationmark.triangle",
                title: "Discogs didn't answer",
                message: "Something went wrong on Discogs. Try again.",
                tint: Color.sp.error,
                identifier: "status.failed"
            )
        }
    }
}
