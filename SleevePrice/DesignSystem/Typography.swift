import SwiftUI

/// A design-system text style. Mulish maps to SF Pro Rounded, Instrument Sans to SF Pro
/// and Spline Sans Mono to SF Mono.
struct SPTextStyle: Equatable {
    let name: String
    let size: CGFloat
    let weight: Font.Weight
    let design: Font.Design
    let lineHeight: CGFloat
    let letterSpacing: CGFloat
    let usesTabularFigures: Bool
    /// The system text style whose Dynamic Type scaling this style follows.
    let relativeTo: Font.TextStyle

    init(
        name: String,
        size: CGFloat,
        weight: Font.Weight,
        design: Font.Design,
        lineHeight: CGFloat,
        letterSpacing: CGFloat = 0,
        usesTabularFigures: Bool = false,
        relativeTo: Font.TextStyle = .body
    ) {
        self.name = name
        self.size = size
        self.weight = weight
        self.design = design
        self.lineHeight = lineHeight
        self.letterSpacing = letterSpacing
        self.usesTabularFigures = usesTabularFigures
        self.relativeTo = relativeTo
    }

    /// The font at the default text size, which is the size in the design system.
    var font: Font {
        font(scale: 1)
    }

    /// The font with its size multiplied by `scale`, the user's Dynamic Type factor.
    func font(scale: CGFloat) -> Font {
        let base = Font.system(size: size * scale, weight: weight, design: design)
        return usesTabularFigures ? base.monospacedDigit() : base
    }

    /// The same style with tabular figures, for counts and years in text styles.
    var tabular: SPTextStyle {
        SPTextStyle(
            name: name,
            size: size,
            weight: weight,
            design: design,
            lineHeight: lineHeight,
            letterSpacing: letterSpacing,
            usesTabularFigures: true,
            relativeTo: relativeTo
        )
    }
}

extension SPTextStyle {
    static let displayLg = SPTextStyle(name: "displayLg", size: 44, weight: .heavy, design: .rounded, lineHeight: 48, letterSpacing: -0.5, usesTabularFigures: true, relativeTo: .largeTitle)
    static let displayLgMobile = SPTextStyle(name: "displayLgMobile", size: 36, weight: .heavy, design: .rounded, lineHeight: 40, letterSpacing: -0.5, usesTabularFigures: true, relativeTo: .largeTitle)
    static let headlineLg = SPTextStyle(name: "headlineLg", size: 28, weight: .bold, design: .rounded, lineHeight: 34, letterSpacing: -0.3, usesTabularFigures: true, relativeTo: .title)
    static let headlineLgMobile = SPTextStyle(name: "headlineLgMobile", size: 24, weight: .bold, design: .rounded, lineHeight: 30, letterSpacing: -0.3, usesTabularFigures: true, relativeTo: .title2)
    static let headlineMd = SPTextStyle(name: "headlineMd", size: 20, weight: .bold, design: .rounded, lineHeight: 26, letterSpacing: -0.2, usesTabularFigures: true, relativeTo: .title3)
    static let titleLg = SPTextStyle(name: "titleLg", size: 18, weight: .semibold, design: .default, lineHeight: 24, relativeTo: .title3)
    static let titleMd = SPTextStyle(name: "titleMd", size: 16, weight: .semibold, design: .default, lineHeight: 22, relativeTo: .headline)
    static let bodyLg = SPTextStyle(name: "bodyLg", size: 16, weight: .regular, design: .default, lineHeight: 24, relativeTo: .body)
    static let bodyMd = SPTextStyle(name: "bodyMd", size: 14, weight: .regular, design: .default, lineHeight: 20, relativeTo: .subheadline)
    static let labelLg = SPTextStyle(name: "labelLg", size: 15, weight: .semibold, design: .default, lineHeight: 20, relativeTo: .callout)
    static let labelMd = SPTextStyle(name: "labelMd", size: 13, weight: .medium, design: .default, lineHeight: 18, relativeTo: .footnote)
    static let labelSm = SPTextStyle(name: "labelSm", size: 12, weight: .medium, design: .default, lineHeight: 16, relativeTo: .caption)
    static let monoSm = SPTextStyle(name: "monoSm", size: 12, weight: .medium, design: .monospaced, lineHeight: 16, usesTabularFigures: true, relativeTo: .caption)

    static let all: [SPTextStyle] = [
        .displayLg, .displayLgMobile, .headlineLg, .headlineLgMobile, .headlineMd,
        .titleLg, .titleMd, .bodyLg, .bodyMd, .labelLg, .labelMd, .labelSm, .monoSm
    ]
}

private struct SPTextStyleModifier: ViewModifier {
    let style: SPTextStyle
    @ScaledMetric private var scale: CGFloat

    init(style: SPTextStyle) {
        self.style = style
        _scale = ScaledMetric(wrappedValue: 1, relativeTo: style.relativeTo)
    }

    func body(content: Content) -> some View {
        content
            .font(style.font(scale: scale))
            .tracking(style.letterSpacing)
            .lineSpacing((style.lineHeight - style.size) * scale)
    }
}

extension View {
    /// Applies font, tracking and line spacing of a design-system text style,
    /// scaled with the user's Dynamic Type setting.
    func spTextStyle(_ style: SPTextStyle, tabular: Bool = false) -> some View {
        modifier(SPTextStyleModifier(style: tabular ? style.tabular : style))
    }
}
