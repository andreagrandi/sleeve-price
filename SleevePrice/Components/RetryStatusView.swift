import AuthenticationServices
import SwiftUI

/// A status view whose "Try again" button turns on once the caller's backoff has passed.
/// A guest who hit the rate limit is offered sign-in first.
struct RetryStatusView: View {
    let content: StatusContent
    let canRetry: () -> Bool
    let onRetry: () -> Void
    var onEdit: (() -> Void)?
    /// Receives the sign-in to run before repeating the request.
    let onSignIn: (@escaping AccountStore.SignInAttempt) -> Void

    @Environment(AccountStore.self) private var account
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession

    var body: some View {
        // The ticks make the view read canRetry again, so the button enables when the time passes.
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            if content.offersSignIn(username: account.username) {
                StatusView(
                    content: content,
                    message: content.guestMessage,
                    primaryAction: .init(
                        title: "Sign in to Discogs",
                        accessibilityIdentifier: "status.signIn",
                        isEnabled: !account.isSigningIn,
                        handler: signIn
                    ),
                    secondaryAction: retryAction,
                    tertiaryAction: editAction,
                    note: account.errorMessage
                )
            } else {
                StatusView(content: content, primaryAction: retryAction, secondaryAction: editAction)
            }
        }
    }

    private var retryAction: StatusView.Action {
        .init(title: "Try again", accessibilityIdentifier: "status.retry", isEnabled: canRetry(), handler: onRetry)
    }

    private var editAction: StatusView.Action? {
        onEdit.map { onEdit in
            .init(title: "Edit search", accessibilityIdentifier: "status.editSearch", handler: onEdit)
        }
    }

    private func signIn() {
        onSignIn { [account, webAuthenticationSession] in
            await account.signIn(authorize: webAuthenticationSession.openSignInPage)
        }
    }
}
