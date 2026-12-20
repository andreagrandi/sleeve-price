import SwiftUI

/// The About screen: the app's version and build number, and a link to the privacy policy.
struct AboutView: View {
    static let privacyPolicyURL = URL(string: "https://sleeveprice.app/privacy/")!

    @State private var page: IdentifiableURL?

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "About Sleeve Price", titleIdentifier: "about.title")
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    TwoLineList {
                        row("Version", value: AppVersion.version, id: "about.version")
                        row("Build", value: AppVersion.build, id: "about.build")
                        Button {
                            page = IdentifiableURL(url: Self.privacyPolicyURL)
                        } label: {
                            HStack(spacing: Spacing.md) {
                                Text("Privacy policy")
                                    .spTextStyle(.bodyLg)
                                    .foregroundStyle(Color.sp.accent)
                                Spacer(minLength: Spacing.md)
                                Image(systemName: "arrow.up.right.square")
                                    .font(.system(size: 16))
                                    .foregroundStyle(Color.sp.accent)
                            }
                            .padding(.horizontal, Spacing.lg)
                            .padding(.vertical, Spacing.md)
                            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressedBackgroundStyle(pressedBackground: Color.sp.surfaceContainerHigh))
                        .accessibilityIdentifier("about.privacyPolicy")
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
        .fullScreenCover(item: $page) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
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
