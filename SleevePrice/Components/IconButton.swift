import SwiftUI

/// A round 44pt button with a single icon, used in screen headers.
struct IconButton: View {
    let systemImage: String
    let accessibilityLabel: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 20))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(
            FilledPressStyle(
                background: Color.sp.surfaceContainerHigh,
                pressedBackground: Color.sp.surfaceContainerHighest,
                foreground: Color.sp.onSurface
            )
        )
        .clipShape(Circle())
        .accessibilityLabel(accessibilityLabel)
    }
}

#Preview("Light") {
    HStack(spacing: Spacing.lg) {
        IconButton(systemImage: "arrow.left", accessibilityLabel: "Back", action: {})
        IconButton(systemImage: "xmark", accessibilityLabel: "Close", action: {})
    }
    .padding(Spacing.pageMargin)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.sp.background)
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    HStack(spacing: Spacing.lg) {
        IconButton(systemImage: "arrow.left", accessibilityLabel: "Back", action: {})
        IconButton(systemImage: "xmark", accessibilityLabel: "Close", action: {})
    }
    .padding(Spacing.pageMargin)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.sp.background)
    .preferredColorScheme(.dark)
}
