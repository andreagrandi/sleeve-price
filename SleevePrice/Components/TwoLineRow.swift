import SwiftUI

/// A tappable list row with a title, a subtitle and an optional thumbnail, caption and trailing text.
struct TwoLineRow<Thumbnail: View>: View {
    let title: String
    let subtitle: String
    var caption: String?
    var trailing: String?
    var isDimmed = false
    let hasThumbnail: Bool
    let thumbnail: Thumbnail
    let action: () -> Void

    init(
        title: String,
        subtitle: String,
        caption: String? = nil,
        trailing: String? = nil,
        isDimmed: Bool = false,
        action: @escaping () -> Void,
        @ViewBuilder thumbnail: () -> Thumbnail
    ) {
        self.title = title
        self.subtitle = subtitle
        self.caption = caption
        self.trailing = trailing
        self.isDimmed = isDimmed
        self.action = action
        self.thumbnail = thumbnail()
        self.hasThumbnail = true
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.md) {
                if hasThumbnail {
                    thumbnail
                        .frame(width: 64, height: 64)
                        .clipShape(Radius.shape(Radius.sm))
                        .overlay(Radius.shape(Radius.sm).stroke(Color.sp.outlineVariant, lineWidth: 1))
                }
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(title)
                        .spTextStyle(.titleMd)
                        .foregroundStyle(isDimmed ? Color.sp.onSurfaceVariant : Color.sp.onSurface)
                    Text(subtitle)
                        .spTextStyle(.bodyMd)
                        .foregroundStyle(Color.sp.onSurfaceVariant)
                    if let caption {
                        Text(caption)
                            .spTextStyle(.labelSm)
                            .foregroundStyle(Color.sp.onSurfaceVariant)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let trailing {
                    Text(trailing)
                        .spTextStyle(.labelMd, tabular: true)
                        .foregroundStyle(isDimmed ? Color.sp.onSurfaceVariant : Color.sp.onSurface)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.sp.onSurfaceVariant)
            }
            .padding(.horizontal, hasThumbnail ? Spacing.md : Spacing.lg)
            .padding(.vertical, Spacing.md)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressedBackgroundStyle(pressedBackground: Color.sp.surfaceContainerHigh))
    }
}

extension TwoLineRow where Thumbnail == EmptyView {
    init(
        title: String,
        subtitle: String,
        caption: String? = nil,
        trailing: String? = nil,
        isDimmed: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.caption = caption
        self.trailing = trailing
        self.isDimmed = isDimmed
        self.action = action
        self.thumbnail = EmptyView()
        self.hasThumbnail = false
    }
}

/// The rounded card that holds a stack of rows, with dividers between them.
struct TwoLineList<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { subviews in
                ForEach(subviews.indices, id: \.self) { index in
                    if index > 0 {
                        Rectangle().fill(Color.sp.outlineVariant).frame(height: 1)
                    }
                    subviews[index]
                }
            }
        }
        .background(Color.sp.surfaceContainer)
        .clipShape(Radius.shape(Radius.lg))
        .overlay(Radius.shape(Radius.lg).stroke(Color.sp.outlineVariant, lineWidth: 1))
    }
}

private struct TwoLineRowPreview: View {
    private func cover(_ systemImage: String) -> some View {
        ZStack {
            Color.sp.surfaceContainerHigh
            Image(systemName: systemImage).foregroundStyle(Color.sp.onSurfaceVariant)
        }
    }

    var body: some View {
        VStack(spacing: Spacing.xl) {
            TwoLineList {
                TwoLineRow(
                    title: "Let It Be",
                    subtitle: "The Beatles · 1970",
                    caption: "LP, Album",
                    action: {},
                    thumbnail: { cover("opticaldisc") }
                )
                TwoLineRow(
                    title: "Let It Be... Naked",
                    subtitle: "The Beatles · 2003",
                    caption: "LP, Album + 7\", Single",
                    action: {},
                    thumbnail: { cover("opticaldisc") }
                )
            }
            TwoLineList {
                TwoLineRow(title: "🇬🇧 UK · 1970", subtitle: "Apple Records · PCS 7096 · LP, Album", trailing: "from €31 · 3 for sale", action: {})
                TwoLineRow(title: "🇮🇹 Italy · 1970", subtitle: "Apple Records · 3C 062-04433 · LP, Reissue", trailing: "None for sale", isDimmed: true, action: {})
            }
        }
        .padding(Spacing.pageMargin)
        .frame(maxHeight: .infinity)
        .background(Color.sp.background)
    }
}

#Preview("Light") {
    TwoLineRowPreview().preferredColorScheme(.light)
}

#Preview("Dark") {
    TwoLineRowPreview().preferredColorScheme(.dark)
}
