import SleevePriceKit
import SwiftUI

/// The result screen. For now it shows the master title and the pressings list.
struct ResultView: View {
    let selection: AlbumSelection
    @Environment(AppRouter.self) private var router
    @State private var model: ResultModel?

    init(selection: AlbumSelection, loader: ResultModel.Loader) {
        self.selection = selection
        _model = State(initialValue: selection.masterID.map { ResultModel(masterID: $0, loader: loader) })
    }

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "Result", titleIdentifier: "result.title") {
                IconButton(systemImage: "gearshape", accessibilityLabel: "Settings", action: router.openSettings)
                    .accessibilityIdentifier("result.settings")
            }
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    if let model {
                        if let master = model.master {
                            Text(master.title)
                                .spTextStyle(.headlineLg)
                                .foregroundStyle(Color.sp.onSurface)
                                .accessibilityIdentifier("result.masterTitle")
                        }
                        Text(String(model.masterID))
                            .spTextStyle(.labelSm)
                            .foregroundStyle(Color.sp.onSurfaceVariant)
                            .accessibilityIdentifier("result.masterID")
                        PressingListView(model: model)
                    } else {
                        Text("This release is not part of a master, so there is no pressings list.")
                            .spTextStyle(.bodyMd)
                            .foregroundStyle(Color.sp.onSurfaceVariant)
                    }
                }
                .padding(.horizontal, Spacing.pageMargin)
            }
            PrimaryButton(title: "Scan another", action: { router.scanAnother() })
                .accessibilityIdentifier("result.scanAnother")
                .padding(.horizontal, Spacing.pageMargin)
                .padding(.bottom, Spacing.lg)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
        .task { await model?.load() }
        .onDisappear { model?.cancel() }
    }
}

#if DEBUG
private extension ResultModel.Loader {
    static let preview = ResultModel.Loader(
        master: { id in Master(id: id, artist: "The Beatles", title: "Let It Be", year: 1970, coverURL: nil, mainReleaseID: nil) },
        versions: { _, _ in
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
