import SwiftUI

/// Placeholder for the camera screen.
struct CameraView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ZStack {
                Text("Sleeve Price")
                    .spTextStyle(.titleLg)
                    .foregroundStyle(Color.sp.onSurface)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("camera.title")
                HStack {
                    Spacer()
                    IconButton(systemImage: "gearshape", accessibilityLabel: "Settings", action: router.openSettings)
                        .accessibilityIdentifier("camera.settings")
                }
            }
            .padding(.horizontal, Spacing.pageMargin)
            .padding(.vertical, Spacing.sm)
            Spacer()
            Text("Placeholder")
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
            Spacer()
            VStack(spacing: Spacing.md) {
                SecondaryButton(title: "Type instead", systemImage: "keyboard", action: { router.present(.searchByText) })
                    .accessibilityIdentifier("camera.typeInstead")
                SecondaryButton(title: "Could not read", action: { router.push(.couldNotRead) })
                    .accessibilityIdentifier("camera.couldNotRead")
                PrimaryButton(title: "Take photo", systemImage: "camera", action: { router.push(.confirmSearch) })
                    .accessibilityIdentifier("camera.takePhoto")
            }
            .padding(.horizontal, Spacing.pageMargin)
            .padding(.bottom, Spacing.lg)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }
}

#Preview("Light") {
    CameraView()
        .environment(AppRouter())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    CameraView()
        .environment(AppRouter())
        .preferredColorScheme(.dark)
}
