import SwiftUI
import Testing
@testable import SleevePrice

struct TypographyTests {
    private struct Expected {
        let style: SPTextStyle
        let size: CGFloat
        let weight: Font.Weight
        let design: Font.Design
        let lineHeight: CGFloat
        let letterSpacing: CGFloat
    }

    private static let expected: [Expected] = [
        Expected(style: .displayLg, size: 44, weight: .heavy, design: .rounded, lineHeight: 48, letterSpacing: -0.5),
        Expected(style: .displayLgMobile, size: 36, weight: .heavy, design: .rounded, lineHeight: 40, letterSpacing: -0.5),
        Expected(style: .headlineLg, size: 28, weight: .bold, design: .rounded, lineHeight: 34, letterSpacing: -0.3),
        Expected(style: .headlineLgMobile, size: 24, weight: .bold, design: .rounded, lineHeight: 30, letterSpacing: -0.3),
        Expected(style: .headlineMd, size: 20, weight: .bold, design: .rounded, lineHeight: 26, letterSpacing: -0.2),
        Expected(style: .titleLg, size: 18, weight: .semibold, design: .default, lineHeight: 24, letterSpacing: 0),
        Expected(style: .titleMd, size: 16, weight: .semibold, design: .default, lineHeight: 22, letterSpacing: 0),
        Expected(style: .bodyLg, size: 16, weight: .regular, design: .default, lineHeight: 24, letterSpacing: 0),
        Expected(style: .bodyMd, size: 14, weight: .regular, design: .default, lineHeight: 20, letterSpacing: 0),
        Expected(style: .labelLg, size: 15, weight: .semibold, design: .default, lineHeight: 20, letterSpacing: 0),
        Expected(style: .labelMd, size: 13, weight: .medium, design: .default, lineHeight: 18, letterSpacing: 0),
        Expected(style: .labelSm, size: 12, weight: .medium, design: .default, lineHeight: 16, letterSpacing: 0),
        Expected(style: .monoSm, size: 12, weight: .medium, design: .monospaced, lineHeight: 16, letterSpacing: 0)
    ]

    @Test func everyStyleMatchesDesignSystemMetrics() {
        #expect(Self.expected.count == 13)
        #expect(SPTextStyle.all.count == 13)
        for item in Self.expected {
            #expect(item.style.size == item.size, "\(item.style.name) size")
            #expect(item.style.weight == item.weight, "\(item.style.name) weight")
            #expect(item.style.design == item.design, "\(item.style.name) design")
            #expect(item.style.lineHeight == item.lineHeight, "\(item.style.name) line height")
            #expect(item.style.letterSpacing == item.letterSpacing, "\(item.style.name) letter spacing")
        }
    }

    @Test func roundedAndMonoStylesUseTabularFigures() {
        let tabularStyles: [SPTextStyle] = [.displayLg, .displayLgMobile, .headlineLg, .headlineLgMobile, .headlineMd, .monoSm]
        for style in tabularStyles {
            #expect(style.usesTabularFigures, "\(style.name) should be tabular")
        }
    }

    @Test func instrumentSansStylesAreProportionalByDefault() {
        let proportional: [SPTextStyle] = [.titleLg, .titleMd, .bodyLg, .bodyMd, .labelLg, .labelMd, .labelSm]
        for style in proportional {
            #expect(!style.usesTabularFigures, "\(style.name) should not be tabular")
        }
    }

    @Test func tabularVariantKeepsMetricsAndTurnsOnTabularFigures() {
        let style = SPTextStyle.labelMd.tabular
        #expect(style.usesTabularFigures)
        #expect(style.size == SPTextStyle.labelMd.size)
        #expect(style.weight == SPTextStyle.labelMd.weight)
        #expect(style.design == SPTextStyle.labelMd.design)
        #expect(style.relativeTo == SPTextStyle.labelMd.relativeTo)
    }

    @Test func everyStyleScalesWithTheClosestSystemTextStyle() {
        let expected: [(SPTextStyle, Font.TextStyle)] = [
            (.displayLg, .largeTitle), (.displayLgMobile, .largeTitle),
            (.headlineLg, .title), (.headlineLgMobile, .title2), (.headlineMd, .title3),
            (.titleLg, .title3), (.titleMd, .headline),
            (.bodyLg, .body), (.bodyMd, .subheadline),
            (.labelLg, .callout), (.labelMd, .footnote), (.labelSm, .caption), (.monoSm, .caption)
        ]
        #expect(expected.count == SPTextStyle.all.count)
        for (style, textStyle) in expected {
            #expect(style.relativeTo == textStyle, "\(style.name) scales with the wrong text style")
        }
    }

    @Test func fontScaleOfOneKeepsTheDesignSize() {
        #expect(SPTextStyle.bodyLg.font(scale: 1) == SPTextStyle.bodyLg.font)
        #expect(SPTextStyle.bodyLg.font(scale: 2) == Font.system(size: 32, weight: .regular, design: .default))
    }
}
