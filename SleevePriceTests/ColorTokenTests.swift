import SwiftUI
import Testing
import UIKit
@testable import SleevePrice

struct ColorTokenTests {
    private static let allNames: [String] = "accent accentBright success warning primary onPrimary primaryContainer onPrimaryContainer secondary onSecondary background onBackground surface surfaceContainerLow surfaceContainer surfaceContainerHigh surfaceContainerHighest onSurface onSurfaceVariant outline outlineVariant error onError".split(separator: " ").map(String.init)

    private static let bundle = Bundle(for: HomeViewModel.self)

    private func hex(named name: String, style: UIUserInterfaceStyle) -> String? {
        let traits = UITraitCollection(userInterfaceStyle: style)
        guard let color = UIColor(named: name, in: Self.bundle, compatibleWith: traits) else { return nil }
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        color.resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return String(format: "%02X%02X%02X", Int((red * 255).rounded()), Int((green * 255).rounded()), Int((blue * 255).rounded()))
    }

    @Test(arguments: [
        ("primary", "C25300", "EA6B19"),
        ("surface", "F2F2F7", "121214"),
        ("surfaceContainerLow", "FFFFFF", "1C1C1E"),
        ("onSurfaceVariant", "636366", "A1A1A6"),
        ("error", "D70015", "FF453A"),
        ("accent", "EA6B19", "EA6B19"),
        ("accentBright", "FF8D4D", "FF8D4D"),
        ("success", "30D158", "30D158"),
        ("warning", "FFD60A", "FFD60A"),
    ])
    func tokenMatchesDesignSystemHexInBothAppearances(name: String, light: String, dark: String) {
        #expect(hex(named: name, style: .light) == light)
        #expect(hex(named: name, style: .dark) == dark)
    }

    @Test func everyTokenResolvesToAColor() {
        #expect(Self.allNames.count == 23)
        for name in Self.allNames {
            #expect(hex(named: name, style: .light) != nil, "Missing light colour \(name)")
            #expect(hex(named: name, style: .dark) != nil, "Missing dark colour \(name)")
        }
    }
}
