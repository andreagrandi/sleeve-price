import SwiftUI

/// A status view whose "Try again" button turns on once the caller's backoff has passed.
struct RetryStatusView: View {
    let content: StatusContent
    let canRetry: () -> Bool
    let onRetry: () -> Void
    var onEdit: (() -> Void)?

    var body: some View {
        // The ticks make the view read canRetry again, so the button enables when the time passes.
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            StatusView(
                content: content,
                primaryAction: .init(
                    title: "Try again",
                    accessibilityIdentifier: "status.retry",
                    isEnabled: canRetry(),
                    handler: onRetry
                ),
                secondaryAction: onEdit.map { onEdit in
                    .init(title: "Edit search", accessibilityIdentifier: "status.editSearch", handler: onEdit)
                }
            )
        }
    }
}
