import SwiftUI

/// Placeholder for the result screen.
struct ResultView: View {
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
    ResultView()
        .environment(AppRouter())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ResultView()
        .environment(AppRouter())
        .preferredColorScheme(.dark)
}
