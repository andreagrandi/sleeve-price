import SwiftUI

/// A quieter full-width button, with a plain text style for low-emphasis actions.
struct SecondaryButton: View {
    enum Style {
        case filled
        case text
    }

    let title: LocalizedStringKey
    var systemImage: String?
    var style: Style = .filled
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        switch style {
        case .filled:
            Button(action: action) { label(minHeight: 48, horizontal: Spacing.xl, vertical: Spacing.md) }
                .buttonStyle(
                    FilledPressStyle(
                        background: Color.sp.surfaceContainerHigh,
                        pressedBackground: Color.sp.surfaceContainerHighest,
                        foreground: Color.sp.onSurface
                    )
                )
                .clipShape(Radius.shape(Radius.md))
                .opacity(isEnabled ? 1 : 0.5)
        case .text:
            Button(action: action) { label(minHeight: 44, horizontal: Spacing.lg, vertical: Spacing.sm) }
                .buttonStyle(
                    TextPressStyle(foreground: Color.sp.onSurfaceVariant, pressedForeground: Color.sp.onSurface)
                )
                .opacity(isEnabled ? 1 : 0.5)
        }
    }

    private func label(minHeight: CGFloat, horizontal: CGFloat, vertical: CGFloat) -> some View {
        HStack(spacing: Spacing.sm) {
            if let systemImage {
                Image(systemName: systemImage).font(.system(size: 20))
            }
            Text(title).spTextStyle(.labelLg)
        }
        .padding(.horizontal, horizontal)
        .padding(.vertical, vertical)
        .frame(maxWidth: style == .filled ? .infinity : nil, minHeight: minHeight)
        .contentShape(Rectangle())
    }
}

#Preview("Light") {
    VStack(spacing: Spacing.lg) {
        SecondaryButton(title: "Retake", action: {})
        SecondaryButton(title: "Edit search", systemImage: "keyboard", action: {})
        SecondaryButton(title: "Retake photo", style: .text, action: {})
    }
    .padding(Spacing.pageMargin)
    .frame(maxHeight: .infinity)
    .background(Color.sp.background)
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    VStack(spacing: Spacing.lg) {
        SecondaryButton(title: "Retake", action: {})
        SecondaryButton(title: "Edit search", systemImage: "keyboard", action: {})
        SecondaryButton(title: "Retake photo", style: .text, action: {})
    }
    .padding(Spacing.pageMargin)
    .frame(maxHeight: .infinity)
    .background(Color.sp.background)
    .preferredColorScheme(.dark)
}
