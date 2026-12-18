import SwiftUI

/// Placeholder for the settings screen.
struct SettingsView: View {
    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "Settings", titleIdentifier: "settings.title")
            Spacer()
            Text("Placeholder")
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }
}

#Preview("Light") {
    SettingsView()
        .environment(AppRouter())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    SettingsView()
        .environment(AppRouter())
        .preferredColorScheme(.dark)
}
