import AuthenticationServices
import SleevePriceKit
import SwiftUI

/// The top of the result: cover, names, the lowest price headline and its note.
struct ResultHeaderView: View {
    let master: Master?
    /// Shown after the year, for example "LP, Album".
    let formatLine: String?
    let headline: ResultModel.HeadlineState
    /// True while some pressings have no price yet, which the texts then say.
    var isPartial = false
    /// The "See listings on Discogs" button is hidden until this is set.
    var onSeeListings: (() -> Void)?
    /// Requests the failed stats again. The button shows only when the headline failed.
    var onRetryStats: (() -> Void)?
    /// Whether the retry button is enabled, read again every second.
    var canRetryStats: () -> Bool = { true }
    /// Receives the sign-in to run before requesting the failed stats again.
    var onSignInForStats: ((@escaping AccountStore.SignInAttempt) -> Void)?
    /// Opens the discogs.com page that holds the data.
    var onAttribution: (() -> Void)?

    private let formatter = PriceFormatter()

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            albumInfo
            priceCard
            // The Discogs terms require this notice to link to the page holding the data.
            Button {
                onAttribution?()
            } label: {
                Text(verbatim: "Data provided by Discogs")
                    .spTextStyle(.labelSm)
                    .underline()
                    .foregroundStyle(Color.sp.onSurfaceVariant)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("result.attribution")
        }
    }

    private var albumInfo: some View {
        HStack(spacing: Spacing.lg) {
            CachedImage(url: master?.coverURL)
            .frame(width: 112, height: 112)
            .clipShape(Radius.shape(Radius.md))
            .overlay(Radius.shape(Radius.md).stroke(Color.sp.outlineVariant, lineWidth: 1))
            .shadow(color: .black.opacity(0.15), radius: 6, x: 0, y: 3)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                if let artist = master?.artist {
                    Text(artist)
                        .spTextStyle(.labelLg)
                        .foregroundStyle(Color.sp.onSurfaceVariant)
                        .accessibilityIdentifier("result.artist")
                }
                Text(master?.title ?? " ")
                    .spTextStyle(.headlineLgMobile)
                    .foregroundStyle(Color.sp.onSurface)
                    .accessibilityIdentifier("result.title")
                if let details {
                    Text(details)
                        .spTextStyle(.bodyMd, tabular: true)
                        .foregroundStyle(Color.sp.onSurfaceVariant)
                        .accessibilityIdentifier("result.details")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var details: String? {
        let parts = [master?.year.map(String.init), formatLine].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var priceCard: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            switch headline {
            case .loading:
                ShimmerView(width: 160, height: 40)
                    .accessibilityIdentifier("result.headline.loading")
            case .nothingForSale:
                CompactStatus(content: isPartial ? .nothingForSaleSoFar : .nothingForSale)
            case .failed(let error):
                FailedStats(
                    content: .content(for: error),
                    onRetry: onRetryStats,
                    canRetry: canRetryStats,
                    onSignIn: onSignInForStats
                )
            case .summary(let summary):
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    headlineText(for: summary)
                    Text(Self.countLine(for: summary, isPartial: isPartial))
                        .spTextStyle(.bodyLg)
                        .foregroundStyle(Color.sp.onSurface)
                        .accessibilityIdentifier("result.countLine")
                }
            }
            Text(Self.noteText(isPartial: isPartial))
                .spTextStyle(.labelSm)
                .foregroundStyle(Color.sp.onSurfaceVariant)
                .accessibilityIdentifier("result.note")
            if let onSeeListings {
                PrimaryButton(title: "See listings on Discogs", systemImage: "arrow.up.right.square", imagePlacement: .trailing, action: onSeeListings)
                    .accessibilityIdentifier("result.seeListings")
            }
        }
        .padding(Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.sp.surfaceContainer, in: Radius.shape(Radius.lg))
        .overlay(Radius.shape(Radius.lg).stroke(Color.sp.outlineVariant, lineWidth: 1))
    }

    private func headlineText(for summary: PriceSummary) -> some View {
        let price = Text(formatter.amount(summary.lowestPrice)).foregroundColor(Color.sp.accentBright)
        return Text("from \(price)")
            .spTextStyle(.displayLgMobile, tabular: true)
            .foregroundStyle(Color.sp.onSurface)
            .accessibilityIdentifier("result.headline")
    }

    static func countLine(for summary: PriceSummary, isPartial: Bool) -> String {
        let copies = summary.copiesForSale == 1
            ? String(localized: "1 vinyl copy")
            : String(localized: "\(summary.copiesForSale) vinyl copies")
        let pressings = summary.pressingsForSale == 1
            ? String(localized: "1 pressing")
            : String(localized: "\(summary.pressingsForSale) pressings")
        return isPartial
            ? String(localized: "\(copies) for sale across \(pressings) so far")
            : String(localized: "\(copies) for sale across \(pressings)")
    }

    static func noteText(isPartial: Bool) -> String {
        isPartial
            ? String(localized: "Lowest price found so far. Shipping not included. Condition not guaranteed.")
            : String(localized: "Lowest listed price. Shipping not included. Condition not guaranteed.")
    }
}

private struct CompactStatus: View {
    let content: StatusContent
    /// Replaces the content's own message when set.
    var message: LocalizedStringResource?

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            Image(systemName: content.systemImage)
                .font(.system(size: 20))
                .foregroundStyle(content.tint)
                .frame(width: 24, height: 24)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(content.title)
                    .spTextStyle(.headlineMd)
                    .foregroundStyle(Color.sp.onSurface)
                    .accessibilityIdentifier(content.identifier)
                Text(message ?? content.message)
                    .spTextStyle(.bodyMd)
                    .foregroundStyle(Color.sp.onSurfaceVariant)
            }
        }
    }
}

/// The failed headline. Its own view, so the header needs an AccountStore only when stats failed.
private struct FailedStats: View {
    let content: StatusContent
    let onRetry: (() -> Void)?
    let canRetry: () -> Bool
    let onSignIn: ((@escaping AccountStore.SignInAttempt) -> Void)?

    @Environment(AccountStore.self) private var account
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession

    var body: some View {
        let offersSignIn = content.offersSignIn(username: account.username)
        VStack(alignment: .leading, spacing: Spacing.md) {
            CompactStatus(content: content, message: offersSignIn ? content.guestMessage : nil)
            if offersSignIn, let onSignIn {
                SecondaryButton(title: "Sign in to Discogs") {
                    onSignIn { [account, webAuthenticationSession] in
                        await account.signIn(authorize: webAuthenticationSession.openSignInPage)
                    }
                }
                .disabled(account.isSigningIn)
                .accessibilityIdentifier("result.signIn")
                if let message = account.errorMessage {
                    Text(message)
                        .spTextStyle(.labelSm)
                        .foregroundStyle(Color.sp.error)
                        .accessibilityIdentifier("status.signInError")
                }
            }
            if let onRetry {
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    SecondaryButton(title: "Try again", action: onRetry)
                        .disabled(!canRetry())
                        .accessibilityIdentifier("result.retryStats")
                }
            }
        }
    }
}

#Preview("Light") {
    ResultHeaderView(
        master: Master(id: 1, artist: "The Beatles", title: "Let It Be", year: 1970, coverURL: nil, mainReleaseID: nil),
        formatLine: "LP, Album",
        headline: .summary(PriceSummary(
            lowestPrice: Price(amount: 25, currencyCode: "EUR"), copiesForSale: 14, pressingsForSale: 8
        )),
        onSeeListings: {}
    )
    .padding(Spacing.pageMargin)
    .background(Color.sp.background)
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    ResultHeaderView(master: nil, formatLine: nil, headline: .loading)
        .padding(Spacing.pageMargin)
        .background(Color.sp.background)
        .preferredColorScheme(.dark)
}
