import SwiftUI

/// A chip that opens a filter menu and shows the chosen value once one is set.
struct FilterChip: View {
    let title: LocalizedStringKey
    var selectedValue: String?
    let action: () -> Void

    private var isSelected: Bool { selectedValue != nil }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xs) {
                (selectedValue.map { Text("\(Text(title)): \($0)") } ?? Text(title))
                    .spTextStyle(.labelMd)
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(isSelected ? Color.sp.onPrimaryContainer : Color.sp.onSurfaceVariant)
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.xs)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(ChipPressStyle(isSelected: isSelected, showsPressedFill: true))
        .accessibilityValue(selectedValue ?? "")
    }
}

/// Capsule chip look shared by filter and toggle chips.
/// The capsule is drawn 40pt tall inside the 44pt hit area.
struct ChipPressStyle: ButtonStyle {
    let isSelected: Bool
    var showsPressedFill = false

    func makeBody(configuration: Configuration) -> some View {
        let fill: Color = isSelected
            ? Color.sp.primaryContainer
            : (configuration.isPressed && showsPressedFill ? Color.sp.surfaceContainerHighest : Color.sp.surfaceContainerHigh)
        configuration.label
            .foregroundStyle(isSelected ? Color.sp.onPrimaryContainer : Color.sp.onSurface)
            .background {
                Radius.full
                    .fill(fill)
                    .overlay(Radius.full.stroke(isSelected ? Color.sp.accent : Color.sp.outlineVariant, lineWidth: 1))
                    .padding(.vertical, 2)
            }
            .animation(Motion.stateChange, value: configuration.isPressed)
            .animation(Motion.stateChange, value: isSelected)
    }
}

#Preview("Light") {
    HStack {
        FilterChip(title: "Year", action: {})
        FilterChip(title: "Year", selectedValue: "1970", action: {})
        FilterChip(title: "Country", action: {})
    }
    .padding(Spacing.pageMargin)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.sp.background)
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    HStack {
        FilterChip(title: "Year", action: {})
        FilterChip(title: "Year", selectedValue: "1970", action: {})
        FilterChip(title: "Country", action: {})
    }
    .padding(Spacing.pageMargin)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.sp.background)
    .preferredColorScheme(.dark)
}
