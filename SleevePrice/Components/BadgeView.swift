import SwiftUI

/// A small read-only label with an icon, such as a barcode match.
struct BadgeView: View {
    let title: String
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: systemImage)
                .font(.system(size: 16))
                .foregroundStyle(tint)
            Text(title)
                .spTextStyle(.labelSm)
                .foregroundStyle(Color.sp.onSurface)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.xs)
        .frame(minHeight: 32)
        .background(Color.sp.surfaceContainerLow, in: Radius.full)
        .overlay(Radius.full.stroke(Color.sp.outlineVariant, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    BadgeView(title: "Barcode found ✓", systemImage: "checkmark.circle.fill", tint: Color.sp.success)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    BadgeView(title: "Barcode found ✓", systemImage: "checkmark.circle.fill", tint: Color.sp.success)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
        .preferredColorScheme(.dark)
}
