import SwiftUI

/// Filled button look with a pressed background colour and optional pressed scale and opacity.
struct FilledPressStyle: ButtonStyle {
    let background: Color
    let pressedBackground: Color
    let foreground: Color
    var pressedScale: CGFloat = 1
    var pressedOpacity: Double = 1

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(foreground)
            .background(configuration.isPressed ? pressedBackground : background)
            .opacity(configuration.isPressed ? pressedOpacity : 1)
            .scaleEffect(configuration.isPressed ? pressedScale : 1)
            .animation(Motion.stateChange, value: configuration.isPressed)
    }
}

/// Text-only button look that changes its colour while pressed.
struct TextPressStyle: ButtonStyle {
    let foreground: Color
    let pressedForeground: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(configuration.isPressed ? pressedForeground : foreground)
            .animation(Motion.stateChange, value: configuration.isPressed)
    }
}

/// Adds a pressed background behind a label that draws its own shape.
struct PressedBackgroundStyle: ButtonStyle {
    let pressedBackground: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? pressedBackground : Color.clear)
            .animation(Motion.stateChange, value: configuration.isPressed)
    }
}
