import SleevePriceKit
import SwiftUI

/// The result screen: the header with the lowest price, then the pressings list.
struct ResultView: View {
    let selection: AlbumSelection
    @Environment(AppRouter.self) private var router
    @State private var model: ResultModel?

    init(selection: AlbumSelection, loader: ResultModel.Loader) {
        self.selection = selection
        _model = State(initialValue: selection.masterID.map { ResultModel(masterID: $0, loader: loader) })
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: Spacing.lg) {
                topBar
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.xl) {
                        if let model {
                            ResultHeaderView(
                                master: model.master,
                                formatLine: model.pressings.first?.formatDescription,
                                headline: model.headline
                            )
                            PressingListView(model: model)
                        } else {
                            Text("This release is not part of a master, so there is no pressings list.")
                                .spTextStyle(.bodyMd)
                                .foregroundStyle(Color.sp.onSurfaceVariant)
                        }
                    }
                    .padding(.horizontal, Spacing.pageMargin)
                    // Keeps the floating pill clear of the last row.
                    .padding(.bottom, 52 + Spacing.xl + Spacing.lg)
                }
            }
            FloatingPill(title: "Scan another", systemImage: "camera.fill", action: { router.scanAnother() })
                .accessibilityIdentifier("result.scanAnother")
                .padding(.bottom, Spacing.xl)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
        .task { await model?.load() }
        .onDisappear { model?.cancel() }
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
#endif

#Preview("Light") {
    ResultView(selection: AlbumSelection(masterID: 24212, releaseID: nil), loader: .preview)
        .environment(AppRouter())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ResultView(selection: AlbumSelection(masterID: 24212, releaseID: nil), loader: .preview)
        .environment(AppRouter())
        .preferredColorScheme(.dark)
}
