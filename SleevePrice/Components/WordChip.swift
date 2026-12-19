import SwiftUI

/// An editable word in the recognised text, with a separate button to remove it.
struct WordChip: View {
    let text: String
    let onEdit: () -> Void
    let onRemove: () -> Void
    /// Identifier for the edit button. The remove button adds ".remove".
    var identifier = "wordChip"

    func edit() {
        onEdit()
    }

    func remove() {
        onRemove()
    }

    var body: some View {
        HStack(spacing: 0) {
            Button(action: edit) {
                Text(text)
                    .spTextStyle(.labelLg)
                    .foregroundStyle(Color.sp.onSurface)
                    .padding(.leading, Spacing.lg)
                    .padding(.trailing, Spacing.sm)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(text)
            .accessibilityHint("Edit")
            .accessibilityIdentifier(identifier == "wordChip" ? "wordChip.edit" : identifier)

            Button(action: remove) {
                Image(systemName: "xmark")
                    .font(.system(size: 16))
                    .frame(width: 28, height: 28)
                    .modifier(RemoveBackground())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressedFlag())
            .accessibilityLabel("Remove \(text)")
            .accessibilityIdentifier("\(identifier).remove")
        }
        .frame(height: 40)
        .background(Color.sp.surfaceContainerHigh, in: Radius.full)
        .overlay(Radius.full.stroke(Color.sp.outlineVariant, lineWidth: 1))
    }
}

private struct PressedKey: EnvironmentKey {
    static let defaultValue = false
}

private extension EnvironmentValues {
    var isRemovePressed: Bool {
        get { self[PressedKey.self] }
        set { self[PressedKey.self] = newValue }
    }
}

private struct PressedFlag: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .environment(\.isRemovePressed, configuration.isPressed)
            .animation(Motion.stateChange, value: configuration.isPressed)
    }
}

private struct RemoveBackground: ViewModifier {
    @Environment(\.isRemovePressed) private var isPressed

    func body(content: Content) -> some View {
        content
            .foregroundStyle(Color.sp.onSurfaceVariant)
            .background(isPressed ? Color.sp.surfaceContainerHighest : Color.clear, in: Circle())
    }
}

#Preview("Light") {
    HStack {
        WordChip(text: "Abbey Road", onEdit: {}, onRemove: {})
        WordChip(text: "Beatles", onEdit: {}, onRemove: {})
    }
    .padding(Spacing.pageMargin)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.sp.background)
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    HStack {
        WordChip(text: "Abbey Road", onEdit: {}, onRemove: {})
        WordChip(text: "Beatles", onEdit: {}, onRemove: {})
    }
    .padding(Spacing.pageMargin)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.sp.background)
    .preferredColorScheme(.dark)
}
