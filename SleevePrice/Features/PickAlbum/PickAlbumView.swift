import SleevePriceKit
import SwiftUI

/// Placeholder for the pick the album screen.
struct PickAlbumView: View {
    let results: [SearchResult]
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "Pick the album", titleIdentifier: "pickAlbum.title")
            Spacer()
            Text("Placeholder")
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
            Spacer()
            PrimaryButton(title: "Open result", action: openResult)
                .accessibilityIdentifier("pickAlbum.openResult")
                .padding(.horizontal, Spacing.pageMargin)
                .padding(.bottom, Spacing.lg)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }
}

extension PickAlbumView {
    private func openResult() {
        let selection = results.first.map { AlbumSelection(masterID: $0.masterID ?? $0.id, releaseID: nil) }
        router.push(.result(selection ?? AlbumSelection(masterID: nil, releaseID: nil)))
    }
}

#Preview("Light") {
    PickAlbumView(results: [])
        .environment(AppRouter())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    PickAlbumView(results: [])
        .environment(AppRouter())
        .preferredColorScheme(.dark)
}
