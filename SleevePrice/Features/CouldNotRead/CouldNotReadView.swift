import SwiftUI

/// Shown when no usable text or barcode was found on the photo.
struct CouldNotReadView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: 0) {
            topBar
            StatusView(
                systemImage: "text.viewfinder",
                title: "Couldn't read this cover",
                message: "No clear text or barcode was detected. Try another angle in brighter light, or type the artist and title instead.",
                titleIdentifier: "couldNotRead.title",
                primaryAction: .init(
                    title: "Type it instead",
                    systemImage: "keyboard",
                    accessibilityIdentifier: "couldNotRead.typeInstead",
                    handler: router.editSearch
                ),
                secondaryAction: .init(
                    title: "Retake",
                    accessibilityIdentifier: "couldNotRead.retake",
                    handler: router.scanAnother
                )
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }

    private var topBar: some View {
        HStack(spacing: Spacing.md) {
            IconButton(systemImage: "arrow.left", accessibilityLabel: "Back to camera", action: router.scanAnother)
                .accessibilityIdentifier("header.back")
            Text("Sleeve Price")
                .spTextStyle(.titleLg)
                .foregroundStyle(Color.sp.onSurface)
            Spacer()
        }
        .padding(.horizontal, Spacing.pageMargin)
        .padding(.vertical, Spacing.sm)
        .frame(minHeight: 44)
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
