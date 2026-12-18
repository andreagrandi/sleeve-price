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

    init(
        name: String,
        size: CGFloat,
        weight: Font.Weight,
        design: Font.Design,
        lineHeight: CGFloat,
        letterSpacing: CGFloat = 0,
        usesTabularFigures: Bool = false
    ) {
        self.name = name
        self.size = size
        self.weight = weight
        self.design = design
        self.lineHeight = lineHeight
        self.letterSpacing = letterSpacing
        self.usesTabularFigures = usesTabularFigures
    }

    var font: Font {
        let base = Font.system(size: size, weight: weight, design: design)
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
            usesTabularFigures: true
        )
    }
}

extension SPTextStyle {
    static let displayLg = SPTextStyle(name: "displayLg", size: 44, weight: .heavy, design: .rounded, lineHeight: 48, letterSpacing: -0.5, usesTabularFigures: true)
    static let displayLgMobile = SPTextStyle(name: "displayLgMobile", size: 36, weight: .heavy, design: .rounded, lineHeight: 40, letterSpacing: -0.5, usesTabularFigures: true)
    static let headlineLg = SPTextStyle(name: "headlineLg", size: 28, weight: .bold, design: .rounded, lineHeight: 34, letterSpacing: -0.3, usesTabularFigures: true)
    static let headlineLgMobile = SPTextStyle(name: "headlineLgMobile", size: 24, weight: .bold, design: .rounded, lineHeight: 30, letterSpacing: -0.3, usesTabularFigures: true)
    static let headlineMd = SPTextStyle(name: "headlineMd", size: 20, weight: .bold, design: .rounded, lineHeight: 26, letterSpacing: -0.2, usesTabularFigures: true)
    static let titleLg = SPTextStyle(name: "titleLg", size: 18, weight: .semibold, design: .default, lineHeight: 24)
    static let titleMd = SPTextStyle(name: "titleMd", size: 16, weight: .semibold, design: .default, lineHeight: 22)
    static let bodyLg = SPTextStyle(name: "bodyLg", size: 16, weight: .regular, design: .default, lineHeight: 24)
    static let bodyMd = SPTextStyle(name: "bodyMd", size: 14, weight: .regular, design: .default, lineHeight: 20)
    static let labelLg = SPTextStyle(name: "labelLg", size: 15, weight: .semibold, design: .default, lineHeight: 20)
    static let labelMd = SPTextStyle(name: "labelMd", size: 13, weight: .medium, design: .default, lineHeight: 18)
    static let labelSm = SPTextStyle(name: "labelSm", size: 12, weight: .medium, design: .default, lineHeight: 16)
    static let monoSm = SPTextStyle(name: "monoSm", size: 12, weight: .medium, design: .monospaced, lineHeight: 16, usesTabularFigures: true)

    static let all: [SPTextStyle] = [
        .displayLg, .displayLgMobile, .headlineLg, .headlineLgMobile, .headlineMd,
        .titleLg, .titleMd, .bodyLg, .bodyMd, .labelLg, .labelMd, .labelSm, .monoSm
    ]
}

private struct SPTextStyleModifier: ViewModifier {
    let style: SPTextStyle

    func body(content: Content) -> some View {
        content
            .font(style.font)
            .tracking(style.letterSpacing)
            .lineSpacing(style.lineHeight - style.size)
    }
}

extension View {
    /// Applies font, tracking and line spacing of a design-system text style.
    func spTextStyle(_ style: SPTextStyle, tabular: Bool = false) -> some View {
        modifier(SPTextStyleModifier(style: tabular ? style.tabular : style))
    }
}
