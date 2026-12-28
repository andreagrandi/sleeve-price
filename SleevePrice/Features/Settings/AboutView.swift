import SwiftUI

/// The About screen: the app icon and version, links to the website, source code and privacy policy,
/// and the author credit. Every link opens in the in-app browser.
struct AboutView: View {
    static let websiteURL = URL(string: "https://sleeveprice.app")!
    static let sourceCodeURL = URL(string: "https://github.com/andreagrandi/sleeve-price")!
    static let privacyPolicyURL = URL(string: "https://sleeveprice.app/privacy/")!
    static let authorURL = URL(string: "https://www.andreagrandi.it")!

    @State private var page: IdentifiableURL?

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "About Sleeve Price", titleIdentifier: "about.title")
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    header
                    TwoLineList {
                        linkRow("Website", systemImage: "globe", url: Self.websiteURL, id: "about.website")
                        linkRow(
                            "Source code on GitHub",
                            systemImage: "chevron.left.forwardslash.chevron.right",
                            url: Self.sourceCodeURL,
                            id: "about.sourceCode"
                        )
                        linkRow(
                            "Privacy policy",
                            systemImage: "hand.raised",
                            url: Self.privacyPolicyURL,
                            id: "about.privacyPolicy"
                        )
                    }
                    footer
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

    private var header: some View {
        VStack(spacing: Spacing.sm) {
            Image("AboutIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 88, height: 88)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .accessibilityHidden(true)
                .padding(.bottom, Spacing.xs)
            Text("Sleeve Price")
                .spTextStyle(.headlineMd)
                .foregroundStyle(Color.sp.onSurface)
            Text("Version \(AppVersion.version) (\(AppVersion.build))")
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
                .accessibilityIdentifier("about.version")
            Text("Sleeve Price shows what a vinyl record sells for on Discogs.")
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
                .padding(.top, Spacing.xs)
                .accessibilityIdentifier("about.summary")
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity)
        .background(Color.sp.surfaceContainer)
        .clipShape(Radius.shape(Radius.lg))
        .overlay(Radius.shape(Radius.lg).stroke(Color.sp.outlineVariant, lineWidth: 1))
    }

    private var footer: some View {
        Button {
            page = IdentifiableURL(url: Self.authorURL)
        } label: {
            Text("Made with ❤️ by **Andrea Grandi**")
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.sm)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Made with love by Andrea Grandi")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("about.author")
    }

    private func linkRow(_ title: LocalizedStringKey, systemImage: String, url: URL, id: String) -> some View {
        Button {
            page = IdentifiableURL(url: url)
        } label: {
            HStack(spacing: Spacing.md) {
                Image(systemName: systemImage)
                    .font(.system(size: 16))
                    .foregroundStyle(Color.sp.accent)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                Text(title)
                    .spTextStyle(.bodyLg)
                    .foregroundStyle(Color.sp.onSurface)
                Spacer(minLength: Spacing.md)
                Image(systemName: "arrow.up.right.square")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.sp.onSurfaceVariant)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressedBackgroundStyle(pressedBackground: Color.sp.surfaceContainerHigh))
        .accessibilityIdentifier(id)
    }
}

#Preview("Light") {
    AboutView().preferredColorScheme(.light)
}

#Preview("Dark") {
    AboutView().preferredColorScheme(.dark)
}
