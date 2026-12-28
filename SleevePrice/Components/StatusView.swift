import SwiftUI

/// A centred message card with one or two actions pinned to the bottom, for empty and error states.
struct StatusView: View {
    struct Action {
        let title: LocalizedStringKey
        var systemImage: String?
        var accessibilityIdentifier: String?
        var isEnabled = true
        let handler: () -> Void
    }

    let systemImage: String
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    var tint: Color = Color.sp.accentBright
    var titleIdentifier: String?
    let primaryAction: Action
    var secondaryAction: Action?
    var tertiaryAction: Action?
    /// An error shown under the message, such as a failed sign-in.
    var note: String?

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            card
                .padding(.horizontal, Spacing.pageMargin)
            Spacer(minLength: 0)
            VStack(spacing: Spacing.md) {
                PrimaryButton(
                    title: primaryAction.title,
                    systemImage: primaryAction.systemImage,
                    action: primaryAction.handler
                )
                .disabled(!primaryAction.isEnabled)
                .accessibilityIdentifier(primaryAction.accessibilityIdentifier ?? "")
                if let secondaryAction {
                    SecondaryButton(
                        title: secondaryAction.title,
                        systemImage: secondaryAction.systemImage,
                        action: secondaryAction.handler
                    )
                    .disabled(!secondaryAction.isEnabled)
                    .accessibilityIdentifier(secondaryAction.accessibilityIdentifier ?? "")
                }
                if let tertiaryAction {
                    SecondaryButton(
                        title: tertiaryAction.title,
                        systemImage: tertiaryAction.systemImage,
                        style: .text,
                        action: tertiaryAction.handler
                    )
                    .disabled(!tertiaryAction.isEnabled)
                    .accessibilityIdentifier(tertiaryAction.accessibilityIdentifier ?? "")
                }
            }
            .padding(.horizontal, Spacing.pageMargin)
            .padding(.bottom, Spacing.section)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var card: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: systemImage)
                .font(.system(size: 28))
                .foregroundStyle(tint)
                .frame(width: 56, height: 56)
                .background {
                    Circle()
                        .fill(Color.sp.surfaceContainerHigh)
                        .environment(\.colorScheme, .dark)
                }
            Text(title)
                .spTextStyle(.headlineLgMobile)
                .foregroundStyle(Color.sp.onSurface)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier(titleIdentifier ?? "")
            Text(message)
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)
            if let note {
                Text(note)
                    .spTextStyle(.labelSm)
                    .foregroundStyle(Color.sp.error)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 320)
                    .accessibilityIdentifier("status.signInError")
            }
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity)
        .background(Color.sp.surfaceContainerLow, in: Radius.shape(Radius.lg))
        .overlay(Radius.shape(Radius.lg).stroke(Color.sp.outlineVariant, lineWidth: 1))
    }
}

extension StatusView {
    /// `message` replaces the content's own message when set.
    init(
        content: StatusContent,
        message: LocalizedStringResource? = nil,
        primaryAction: Action,
        secondaryAction: Action? = nil,
        tertiaryAction: Action? = nil,
        note: String? = nil
    ) {
        self.init(
            systemImage: content.systemImage,
            title: content.title,
            message: message ?? content.message,
            tint: content.tint,
            titleIdentifier: content.identifier,
            primaryAction: primaryAction,
            secondaryAction: secondaryAction,
            tertiaryAction: tertiaryAction,
            note: note
        )
    }
}

private let previewMessage: LocalizedStringResource = "No clear text or barcode was detected. Try another angle in brighter light, or type the artist and title instead."

#Preview("Light") {
    StatusView(
        systemImage: "doc.text.magnifyingglass",
        title: "Couldn't read this cover",
        message: previewMessage,
        primaryAction: .init(title: "Type it instead", systemImage: "keyboard", handler: {}),
        secondaryAction: .init(title: "Retake", handler: {})
    )
    .background(Color.sp.background)
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    StatusView(
        systemImage: "doc.text.magnifyingglass",
        title: "Couldn't read this cover",
        message: previewMessage,
        primaryAction: .init(title: "Type it instead", systemImage: "keyboard", handler: {}),
        secondaryAction: .init(title: "Retake", handler: {})
    )
    .background(Color.sp.background)
    .preferredColorScheme(.dark)
}

#Preview("Error, no secondary action") {
    StatusView(
        systemImage: "exclamationmark.triangle.fill",
        title: "Couldn't load prices",
        message: "Check your connection and try again.",
        tint: Color.sp.error,
        primaryAction: .init(title: "Try again", handler: {})
    )
    .background(Color.sp.background)
    .preferredColorScheme(.dark)
}
