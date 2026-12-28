import SwiftUI

/// A chip that switches a filter on or off.
struct ToggleChip: View {
    let title: LocalizedStringKey
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            Text(title)
                .spTextStyle(.labelMd)
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.xs)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(ChipPressStyle(isSelected: isOn))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

private struct ToggleChipPreview: View {
    @State private var forSale = true
    @State private var other = false

    var body: some View {
        HStack {
            ToggleChip(title: "For sale only", isOn: $forSale)
            ToggleChip(title: "For sale only", isOn: $other)
        }
    }
}

#Preview("Light") {
    ToggleChipPreview()
        .padding(Spacing.pageMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ToggleChipPreview()
        .padding(Spacing.pageMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
        .preferredColorScheme(.dark)
}
