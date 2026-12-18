import SwiftUI

/// Placeholder for the pick the album screen.
struct PickAlbumView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "Pick the album", titleIdentifier: "pickAlbum.title")
            Spacer()
            Text("Placeholder")
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
            Spacer()
            PrimaryButton(title: "Open result", action: { router.push(.result) })
                .accessibilityIdentifier("pickAlbum.openResult")
                .padding(.horizontal, Spacing.pageMargin)
                .padding(.bottom, Spacing.lg)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }
}

#Preview("Light") {
    PickAlbumView()
        .environment(AppRouter())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    PickAlbumView()
        .environment(AppRouter())
        .preferredColorScheme(.dark)
}
