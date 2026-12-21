import AuthenticationServices
import SleevePriceKit
import SwiftUI

/// The settings group that signs in to Discogs, shows the username and signs out.
struct DiscogsAccountSection: View {
    @Environment(AccountStore.self) private var account
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Discogs account")
                .spTextStyle(.labelMd)
                .textCase(.uppercase)
                .foregroundStyle(Color.sp.onSurfaceVariant)
                .padding(.horizontal, Spacing.sm)
                .accessibilityIdentifier("settings.group.account")
            TwoLineList {
                if let username = account.username {
                    HStack(spacing: Spacing.md) {
                        Text("Signed in as")
                            .spTextStyle(.bodyLg)
                            .foregroundStyle(Color.sp.onSurface)
                        Spacer(minLength: Spacing.md)
                        Text(username)
                            .spTextStyle(.bodyMd)
                            .foregroundStyle(Color.sp.onSurfaceVariant)
                            .lineLimit(1)
                    }
                    .modifier(RowLayout())
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("settings.account.username")
                    button("Sign out", id: "settings.account.signOut") { await account.signOut() }
                } else {
                    button("Sign in to Discogs", id: "settings.account.signIn") {
                        await account.signIn(authorize: openSignInPage)
                    }
                    .disabled(account.isSigningIn)
                }
            }
            if let message = account.errorMessage {
                note(message, color: Color.sp.error, id: "settings.account.error")
            } else if account.username == nil {
                note(
                    "Optional. With your own account, other people's searches do not slow yours down.",
                    color: Color.sp.onSurfaceVariant,
                    id: "settings.account.note"
                )
            }
        }
    }

    private func button(_ title: String, id: String, action: @escaping @MainActor () async -> Void) -> some View {
        Button {
            Task { await action() }
        } label: {
            HStack {
                Text(title)
                    .spTextStyle(.bodyLg)
                    .foregroundStyle(Color.sp.accent)
                Spacer()
                if account.isSigningIn { ProgressView() }
            }
            .modifier(RowLayout())
        }
        .buttonStyle(PressedBackgroundStyle(pressedBackground: Color.sp.surfaceContainerHigh))
        .accessibilityIdentifier(id)
    }

    private func note(_ text: String, color: Color, id: String) -> some View {
        Text(text)
            .spTextStyle(.labelSm)
            .foregroundStyle(color)
            .padding(.horizontal, Spacing.sm)
            .accessibilityIdentifier(id)
    }

    /// Opens discogs.com in the system sign-in sheet. The app never sees the password.
    private func openSignInPage(_ page: URL) async throws -> URL? {
        do {
            return try await webAuthenticationSession.authenticate(
                using: page,
                callbackURLScheme: DiscogsSignIn.callbackScheme
            )
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            return nil
        }
    }

    private struct RowLayout: ViewModifier {
        func body(content: Content) -> some View {
            content
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.md)
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                .contentShape(Rectangle())
        }
    }
}

