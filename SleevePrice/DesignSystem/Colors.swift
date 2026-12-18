import SwiftUI

/// Design-system colour tokens, backed by the asset catalog.
extension Color {
    enum sp {
        static let accent = Color("accent", bundle: .main)
        static let accentBright = Color("accentBright", bundle: .main)
        static let success = Color("success", bundle: .main)
        static let warning = Color("warning", bundle: .main)
        static let primary = Color("primary", bundle: .main)
        static let onPrimary = Color("onPrimary", bundle: .main)
        static let primaryContainer = Color("primaryContainer", bundle: .main)
        static let onPrimaryContainer = Color("onPrimaryContainer", bundle: .main)
        static let secondary = Color("secondary", bundle: .main)
        static let onSecondary = Color("onSecondary", bundle: .main)
        static let background = Color("background", bundle: .main)
        static let onBackground = Color("onBackground", bundle: .main)
        static let surface = Color("surface", bundle: .main)
        static let surfaceContainerLow = Color("surfaceContainerLow", bundle: .main)
        static let surfaceContainer = Color("surfaceContainer", bundle: .main)
        static let surfaceContainerHigh = Color("surfaceContainerHigh", bundle: .main)
        static let surfaceContainerHighest = Color("surfaceContainerHighest", bundle: .main)
        static let onSurface = Color("onSurface", bundle: .main)
        static let onSurfaceVariant = Color("onSurfaceVariant", bundle: .main)
        static let outline = Color("outline", bundle: .main)
        static let outlineVariant = Color("outlineVariant", bundle: .main)
        static let error = Color("error", bundle: .main)
        static let onError = Color("onError", bundle: .main)
    }
}
