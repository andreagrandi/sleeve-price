import SleevePriceKit
import SwiftUI

/// Lists the albums a search matched so the user can choose one.
struct PickAlbumView: View {
    private let model: PickAlbumModel
    @Environment(AppRouter.self) private var router

    init(results: [SearchResult], code: ScannedCode? = nil) {
        model = PickAlbumModel(results: results, code: code)
    }

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "Pick the album", titleIdentifier: "pickAlbum.title")
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.md) {
                    Text(model.countLine)
                        .spTextStyle(.bodyMd)
                        .foregroundStyle(Color.sp.onSurfaceVariant)
                        .accessibilityIdentifier("pickAlbum.count")
                    TwoLineList {
                        ForEach(Array(model.rows.enumerated()), id: \.offset) { index, row in
                            TwoLineRow(
                                title: row.title,
                                subtitle: row.subtitle,
                                caption: row.caption,
                                action: { router.push(.result(row.source)) },
                                thumbnail: { thumbnail(row.thumbURL) }
                            )
                            .accessibilityIdentifier("pickAlbum.row.\(index)")
                        }
                    }
                    SecondaryButton(title: "Not here? Edit search", action: router.editSearch)
                        .accessibilityIdentifier("pickAlbum.editSearch")
                        .padding(.top, Spacing.md)
                }
                .padding(.horizontal, Spacing.pageMargin)
                .padding(.bottom, Spacing.lg)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }

    private func thumbnail(_ url: URL?) -> some View {
        AsyncImage(url: url) { phase in
            if let image = phase.image {
                image.resizable().scaledToFill()
            } else {
                Color.sp.surfaceContainer
            }
        }
    }
}

#Preview("Light") {
    PickAlbumView(results: PickAlbumPreview.results)
        .environment(AppRouter())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    PickAlbumView(results: PickAlbumPreview.results)
        .environment(AppRouter())
        .preferredColorScheme(.dark)
}

private enum PickAlbumPreview {
    static let results = [
        SearchResult(
            id: 24212, type: "master", masterID: nil, artist: "The Beatles", title: "Let It Be", year: 1970,
            thumbURL: nil, coverURL: nil, formats: ["Vinyl", "LP", "Album"], labels: [],
            catalogueNumber: nil, country: nil
        ),
        SearchResult(
            id: 2, type: "master", masterID: nil, artist: "The Beatles", title: "Let It Be... Naked", year: 2003,
            thumbURL: nil, coverURL: nil, formats: ["Vinyl", "LP"], labels: [], catalogueNumber: nil, country: nil
        )
    ]
}
