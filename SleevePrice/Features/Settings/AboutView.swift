import SwiftUI

/// The About screen: the app's version and build number.
struct AboutView: View {
    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "About Sleeve Price", titleIdentifier: "about.title")
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    TwoLineList {
                        row("Version", value: AppVersion.version, id: "about.version")
                        row("Build", value: AppVersion.build, id: "about.build")
                    }
                    Text("Sleeve Price shows what a vinyl record sells for on Discogs.")
                        .spTextStyle(.bodyMd)
                        .foregroundStyle(Color.sp.onSurfaceVariant)
                        .padding(.horizontal, Spacing.sm)
                        .accessibilityIdentifier("about.summary")
                }
                .padding(.horizontal, Spacing.pageMargin)
                .padding(.bottom, Spacing.section)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }

    private func row(_ title: String, value: String, id: String) -> some View {
        HStack(spacing: Spacing.md) {
            Text(title)
                .spTextStyle(.bodyLg)
                .foregroundStyle(Color.sp.onSurface)
            Spacer(minLength: Spacing.md)
            Text(value)
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
                .accessibilityIdentifier("\(id).value")
        }
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.md)
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
    }
}

#Preview("Light") {
    AboutView().preferredColorScheme(.light)
}
