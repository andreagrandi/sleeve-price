#if DEBUG
import SwiftUI

/// A debug screen that shows one of each tappable component, used by the touch target UI tests.
struct ComponentGallery: View {
    @State private var lastAction = "none"
    @State private var isToggleOn = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                Text(lastAction)
                    .accessibilityIdentifier("gallery.lastAction")
                PrimaryButton(title: "Type it instead", systemImage: "keyboard") { lastAction = "primary" }
                    .accessibilityIdentifier("gallery.primaryButton")
                SecondaryButton(title: "Retake") { lastAction = "secondary" }
                    .accessibilityIdentifier("gallery.secondaryButton")
                SecondaryButton(title: "Retake photo", style: .text) { lastAction = "text" }
                    .accessibilityIdentifier("gallery.textButton")
                IconButton(systemImage: "arrow.left", accessibilityLabel: "Back") { lastAction = "icon" }
                    .accessibilityIdentifier("gallery.iconButton")
                WordChip(text: "Abbey Road", onEdit: { lastAction = "edit" }, onRemove: { lastAction = "remove" })
                FilterChip(title: "Year", selectedValue: "1970") { lastAction = "filter" }
                    .accessibilityIdentifier("gallery.filterChip")
                ToggleChip(title: "For sale only", isOn: $isToggleOn)
                    .accessibilityIdentifier("gallery.toggleChip")
                TwoLineList {
                    TwoLineRow(title: "UK first pressing", subtitle: "1969 · Apple Records", trailing: "from €31 · 3 for sale") {
                        lastAction = "row"
                    }
                    .accessibilityIdentifier("gallery.twoLineRow")
                }
                FloatingPill(title: "Scan another", systemImage: "camera.fill") { lastAction = "pill" }
                    .accessibilityIdentifier("gallery.floatingPill")
            }
            .padding(Spacing.pageMargin)
        }
        .background(Color.sp.background)
    }
}

#Preview("Light") {
    ComponentGallery().preferredColorScheme(.light)
}

#Preview("Dark") {
    ComponentGallery().preferredColorScheme(.dark)
}
#endif
