import SwiftUI

/// A pill button that floats over a screen, such as "Scan another".
struct FloatingPill: View {
    let title: LocalizedStringKey
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                Image(systemName: systemImage)
                    .font(.system(size: 20))
                    .foregroundStyle(Color.sp.accent)
                Text(title).spTextStyle(.labelLg)
            }
            .foregroundStyle(Color.sp.onSurface)
            .padding(.horizontal, Spacing.xl)
            .padding(.vertical, Spacing.md)
            .frame(minHeight: 52)
            .background(Color.sp.surfaceContainerHighest, in: Radius.full)
            .overlay(Radius.full.stroke(Color.sp.outlineVariant, lineWidth: 1))
            .shadow(color: .black.opacity(0.25), radius: 20, x: 0, y: 8)
            .contentShape(Radius.full)
        }
        .buttonStyle(ScalePressStyle(pressedScale: 0.97))
    }
}

private struct ScalePressStyle: ButtonStyle {
    let pressedScale: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1)
            .animation(Motion.stateChange, value: configuration.isPressed)
    }
}

#Preview("Light") {
    VStack {
        Spacer()
        FloatingPill(title: "Scan another", systemImage: "camera.fill", action: {})
            .padding(.bottom, Spacing.section)
    }
    .frame(maxWidth: .infinity)
    .background(Color.sp.background)
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    VStack {
        Spacer()
        FloatingPill(title: "Scan another", systemImage: "camera.fill", action: {})
            .padding(.bottom, Spacing.section)
    }
    .frame(maxWidth: .infinity)
    .background(Color.sp.background)
    .preferredColorScheme(.dark)
}
