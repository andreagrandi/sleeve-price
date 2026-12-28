import SwiftUI

/// The Discogs attribution: the notice the Discogs API terms require, and a link to discogs.com.
struct DiscogsAttributionView: View {
    @State private var page: IdentifiableURL?

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ScreenHeader(title: "Discogs attribution", titleIdentifier: "attribution.title")
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    TwoLineList {
                        VStack(alignment: .leading, spacing: Spacing.md) {
                            // The wording is fixed by the Discogs API terms, see docs/discogs-terms.md.
                            Text(verbatim: "This application uses Discogs’ API but is not affiliated with, sponsored or endorsed by Discogs. ‘Discogs’ is a trademark of Zink Media, LLC.")
                                .spTextStyle(.bodyMd)
                                .foregroundStyle(Color.sp.onSurface)
                                .accessibilityIdentifier("attribution.notice")
                            Text("Prices, pressings and covers are data provided by Discogs.")
                                .spTextStyle(.bodyMd)
                                .foregroundStyle(Color.sp.onSurfaceVariant)
                                .accessibilityIdentifier("attribution.data")
                        }
                        .padding(Spacing.lg)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Button {
                            page = IdentifiableURL(url: URL(string: "https://www.discogs.com")!)
                        } label: {
                            HStack(spacing: Spacing.md) {
                                Text("Visit discogs.com")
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
                        .accessibilityIdentifier("attribution.link")
                    }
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
}

#Preview("Light") {
    DiscogsAttributionView().preferredColorScheme(.light)
}
