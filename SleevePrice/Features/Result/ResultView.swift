import SleevePriceKit
import SwiftUI

/// The result screen: the header with the lowest price, then the pressings list.
struct ResultView: View {
    @Environment(AppRouter.self) private var router
    @Environment(AccountStore.self) private var account
    @State private var model: ResultModel
    @State private var listing: IdentifiableURL?
    #if DEBUG
    /// UI tests launch with -RecordOpenedURLs to read the opened link instead of driving Safari.
    private let recordsOpenedURLs = ProcessInfo.processInfo.arguments.contains("-RecordOpenedURLs")
    @State private var recordedURL: URL?
    #endif

    init(source: ResultSource, loader: ResultModel.Loader, settings: SettingsStore) {
        var preferredCountry = settings.preferredCountry
        #if DEBUG
        // Opens the result with a country filter applied, for screenshots: -resultCountry UK
        preferredCountry = ProcessInfo.processInfo.value(afterFlag: "-resultCountry") ?? preferredCountry
        #endif
        _model = State(initialValue: ResultModel(
            source: source,
            currency: { settings.currency },
            listingSettings: { settings.listingSettings },
            preferredCountry: preferredCountry,
            loader: loader
        ))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: Spacing.lg) {
                topBar
                if case .failed(let error) = model.loadState {
                    RetryStatusView(
                        content: .content(for: error),
                        canRetry: { model.canRetry },
                        onRetry: { Task { await model.retry() } },
                        onSignIn: { signIn in Task { await model.retry(afterSignIn: signIn) } }
                    )
                    .padding(.bottom, pillClearance)
                } else {
                    resultList
                }
            }
            FloatingPill(title: "Scan another", systemImage: "camera.fill", action: { router.scanAnother() })
                .accessibilityIdentifier("result.scanAnother")
                .padding(.bottom, Spacing.xl)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
        #if DEBUG
        .overlay(alignment: .top) {
            if let recordedURL {
                Text(recordedURL.absoluteString)
                    .font(.caption2)
                    .lineLimit(1)
                    .accessibilityIdentifier("debug.openedURL")
            }
        }
        #endif
        .fullScreenCover(item: $listing) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
        .task { await model.load() }
        .onDisappear { model.cancel() }
        // Signing in from Settings lifts the guest backoff too.
        .onChange(of: account.username) { _, username in
            if username != nil { model.openRetryGate() }
        }
    }

    /// Keeps the floating pill clear of the last row.
    private let pillClearance = 52 + Spacing.xl + Spacing.lg

    private var resultList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                ResultHeaderView(
                    master: model.master,
                    formatLine: model.pressings.first?.formatDescription,
                    headline: model.headline,
                    isPartial: model.isHeadlinePartial,
                    onSeeListings: { open(model.seeListingsURL) },
                    onRetryStats: model.retryStats,
                    canRetryStats: { model.canRetry },
                    onSignInForStats: { signIn in Task { await model.retryStats(afterSignIn: signIn) } },
                    onAttribution: { open(model.attributionURL) }
                )
                PressingListView(model: model, onOpen: { open(model.listingURL(for: $0)) })
            }
            .padding(.horizontal, Spacing.pageMargin)
            .padding(.bottom, pillClearance)
        }
    }

    private func open(_ url: URL?) {
        guard let url else { return }
        #if DEBUG
        if recordsOpenedURLs {
            recordedURL = url
            return
        }
        #endif
        listing = IdentifiableURL(url: url)
    }

    private var topBar: some View {
        HStack {
            IconButton(systemImage: "arrow.left", accessibilityLabel: "Back", action: router.pop)
                .accessibilityIdentifier("header.back")
            Spacer()
            IconButton(systemImage: "gearshape", accessibilityLabel: "Settings", action: router.openSettings)
                .accessibilityIdentifier("result.settings")
        }
        .padding(.horizontal, Spacing.pageMargin)
        .padding(.vertical, Spacing.sm)
    }
}

#if DEBUG
private extension ResultModel.Loader {
    static let preview = ResultModel.Loader(
        master: { id in Master(id: id, artist: "The Beatles", title: "Let It Be", year: 1970, coverURL: nil, mainReleaseID: nil) },
        versions: { _, _, _ in
            PressingPage(
                pressings: [
                    Pressing(
                        releaseID: 1, title: "Let It Be", country: "UK", year: 1970, label: "Apple Records",
                        catalogueNumber: "PCS 7096", formatDescription: "LP, Album", thumbURL: nil
                    )
                ],
                nextPage: nil, availableCountries: [], availableYears: []
            )
        },
        stats: { _, _ in
            PressingStats(lowestPrice: Price(amount: 31, currencyCode: "EUR"), forSaleCount: 3, blockedFromSale: false)
        }
    )
}

#Preview("Light") {
    ResultView(source: .master(id: 24212, album: nil), loader: .preview, settings: SettingsStore(defaults: UserDefaults(suiteName: "preview")!))
        .environment(AppRouter())
        .environment(AccountStore.preview())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ResultView(source: .master(id: 24212, album: nil), loader: .preview, settings: SettingsStore(defaults: UserDefaults(suiteName: "preview")!))
        .environment(AppRouter())
        .environment(AccountStore.preview())
        .preferredColorScheme(.dark)
}
#endif
