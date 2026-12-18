import SwiftUI

/// Placeholder for the could not read screen.
struct CouldNotReadView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "Could not read the cover", titleIdentifier: "couldNotRead.title")
            Spacer()
            Text("Placeholder")
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
            Spacer()
            PrimaryButton(title: "Type it instead", action: { router.present(.searchByText) })
                .accessibilityIdentifier("couldNotRead.typeInstead")
                .padding(.horizontal, Spacing.pageMargin)
                .padding(.bottom, Spacing.lg)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }
}

#Preview("Light") {
    CouldNotReadView()
        .environment(AppRouter())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    CouldNotReadView()
        .environment(AppRouter())
        .preferredColorScheme(.dark)
}
