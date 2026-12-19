import SwiftUI

/// Placeholder for the result screen.
struct ResultView: View {
    let selection: AlbumSelection
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "Result", titleIdentifier: "result.title") {
                IconButton(systemImage: "gearshape", accessibilityLabel: "Settings", action: router.openSettings)
                    .accessibilityIdentifier("result.settings")
            }
            Spacer()
            Text("Placeholder")
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
            Text(selection.masterID.map(String.init) ?? "none")
                .spTextStyle(.labelSm)
                .foregroundStyle(Color.sp.onSurfaceVariant)
                .accessibilityIdentifier("result.masterID")
            Spacer()
            PrimaryButton(title: "Scan another", action: { router.scanAnother() })
                .accessibilityIdentifier("result.scanAnother")
                .padding(.horizontal, Spacing.pageMargin)
                .padding(.bottom, Spacing.lg)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }
}

#Preview("Light") {
    ResultView(selection: AlbumSelection(masterID: 24212, releaseID: nil))
        .environment(AppRouter())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ResultView(selection: AlbumSelection(masterID: 24212, releaseID: nil))
        .environment(AppRouter())
        .preferredColorScheme(.dark)
}
