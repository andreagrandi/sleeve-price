import SwiftUI

/// Placeholder for the confirm search screen.
struct ConfirmSearchView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "Confirm search", titleIdentifier: "confirmSearch.title")
            Spacer()
            Text("Placeholder")
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
            Spacer()
            PrimaryButton(title: "Search", action: { router.push(.result(AlbumSelection(masterID: 24212, releaseID: nil))) })
                .accessibilityIdentifier("confirmSearch.search")
                .padding(.horizontal, Spacing.pageMargin)
                .padding(.bottom, Spacing.lg)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }
}

#Preview("Light") {
    ConfirmSearchView()
        .environment(AppRouter())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ConfirmSearchView()
        .environment(AppRouter())
        .preferredColorScheme(.dark)
}
