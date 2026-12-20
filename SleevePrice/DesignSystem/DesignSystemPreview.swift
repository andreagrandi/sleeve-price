#if DEBUG
import SwiftUI

struct DesignSystemPreview: View {
    @State private var showsSurface = true

    private static let colors: [(name: String, color: Color)] = [
        ("accent", Color.sp.accent),
        ("accentBright", Color.sp.accentBright),
        ("success", Color.sp.success),
        ("warning", Color.sp.warning),
        ("primary", Color.sp.primary),
        ("onPrimary", Color.sp.onPrimary),
        ("primaryContainer", Color.sp.primaryContainer),
        ("onPrimaryContainer", Color.sp.onPrimaryContainer),
        ("secondary", Color.sp.secondary),
        ("onSecondary", Color.sp.onSecondary),
        ("background", Color.sp.background),
        ("onBackground", Color.sp.onBackground),
        ("surface", Color.sp.surface),
        ("surfaceContainerLow", Color.sp.surfaceContainerLow),
        ("surfaceContainer", Color.sp.surfaceContainer),
        ("surfaceContainerHigh", Color.sp.surfaceContainerHigh),
        ("surfaceContainerHighest", Color.sp.surfaceContainerHighest),
        ("onSurface", Color.sp.onSurface),
        ("onSurfaceVariant", Color.sp.onSurfaceVariant),
        ("outline", Color.sp.outline),
        ("outlineVariant", Color.sp.outlineVariant),
        ("error", Color.sp.error),
        ("onError", Color.sp.onError),
    ]

    private static let spacing: [(name: String, value: CGFloat)] = [
        ("xs", Spacing.xs), ("sm", Spacing.sm), ("md", Spacing.md), ("lg", Spacing.lg),
        ("xl", Spacing.xl), ("section", Spacing.section), ("pageMargin", Spacing.pageMargin)
    ]

    private static let radii: [(name: String, value: CGFloat)] = [
        ("sm", Radius.sm), ("md", Radius.md), ("lg", Radius.lg), ("xl", Radius.xl)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.section) {
                colorSection
                typographySection
                spacingSection
                radiusSection
                motionSection
            }
            .padding(Spacing.pageMargin)
        }
        .background(Color.sp.background)
    }

    private var colorSection: some View {
        section("Colors") {
            ForEach(Self.colors, id: \.name) { token in
                HStack(spacing: Spacing.md) {
                    Radius.shape(Radius.sm)
                        .fill(token.color)
                        .overlay(Radius.shape(Radius.sm).stroke(Color.sp.outlineVariant))
                        .frame(width: 44, height: 28)
                    Text(token.name)
                        .spTextStyle(.monoSm)
                        .foregroundStyle(Color.sp.onSurface)
                }
            }
        }
    }

    private var typographySection: some View {
        section("Typography") {
            ForEach(SPTextStyle.all, id: \.name) { style in
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(style.name)
                        .spTextStyle(.monoSm)
                        .foregroundStyle(Color.sp.onSurfaceVariant)
                    Text("from \u{20AC}25 \u{00B7} 14 pressings \u{00B7} 1973")
                        .spTextStyle(style)
                        .foregroundStyle(Color.sp.onSurface)
                }
            }
        }
    }

    private var spacingSection: some View {
        section("Spacing") {
            ForEach(Self.spacing, id: \.name) { token in
                HStack(spacing: Spacing.md) {
                    Text("\(token.name) \(Int(token.value))")
                        .spTextStyle(.monoSm)
                        .foregroundStyle(Color.sp.onSurface)
                        .frame(width: 110, alignment: .leading)
                    Rectangle()
                        .fill(Color.sp.accent)
                        .frame(width: token.value, height: Spacing.lg)
                }
            }
        }
    }

    private var radiusSection: some View {
        section("Radius") {
            HStack(spacing: Spacing.md) {
                ForEach(Self.radii, id: \.name) { token in
                    radiusSample(name: "\(token.name) \(Int(token.value))", shape: Radius.shape(token.value))
                }
                radiusSample(name: "full", shape: Radius.full)
            }
        }
    }

    private func radiusSample<S: Shape>(name: String, shape: S) -> some View {
        VStack(spacing: Spacing.xs) {
            shape
                .fill(Color.sp.surfaceContainerHigh)
                .overlay(shape.stroke(Color.sp.outline))
                .frame(width: 56, height: 56)
            Text(name)
                .spTextStyle(.labelSm)
                .foregroundStyle(Color.sp.onSurfaceVariant)
        }
    }

    private var motionSection: some View {
        section("Motion") {
            Button("Toggle") { showsSurface.toggle() }
                .spTextStyle(.labelLg)
                .tint(Color.sp.primary)
            motionRow(name: "stateChange 100 ms", animation: Motion.stateChange)
            motionRow(name: "surfaceEnter 250 ms", animation: Motion.surfaceEnter)
            motionRow(name: "surfaceExit 150 ms", animation: Motion.surfaceExit)
        }
    }

    private func motionRow(name: String, animation: Animation) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(name)
                .spTextStyle(.monoSm)
                .foregroundStyle(Color.sp.onSurface)
            Capsule()
                .fill(Color.sp.accent)
                .frame(width: 24, height: 24)
                .offset(x: showsSurface ? 0 : 200)
                .animation(animation, value: showsSurface)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(title)
                .spTextStyle(.headlineMd)
                .foregroundStyle(Color.sp.primary)
            content()
        }
    }
}

#Preview("Light") {
    DesignSystemPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    DesignSystemPreview()
        .preferredColorScheme(.dark)
}
#endif
