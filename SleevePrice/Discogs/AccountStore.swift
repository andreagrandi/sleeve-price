import Foundation
import Observation
import SleevePriceKit

/// The signed-in Discogs account. It tells the client which token signs the requests.
@Observable
@MainActor
final class AccountStore {
    typealias SignIn = @MainActor (DiscogsSignIn.Authorize) async throws(DiscogsError) -> DiscogsAccount?

    /// Runs sign-in from a screen that waits for it. True when it succeeded.
    typealias SignInAttempt = @MainActor () async -> Bool

    static let installedKey = "accountStoreInstalled"

    private(set) var username: String?
    private(set) var isSigningIn = false
    private(set) var errorMessage: String?

    private var accessToken: OAuthToken?
    private let storage: any AccountStorage
    private let client: DiscogsClient
    private let runSignIn: SignIn

    init(account: DiscogsAccount?, storage: any AccountStorage, client: DiscogsClient, signIn: @escaping SignIn) {
        username = account?.username
        accessToken = account?.accessToken
        self.storage = storage
        self.client = client
        runSignIn = signIn
    }

    /// Reads the saved account. The Keychain outlives the app, so a new install first deletes what an old one left.
    static func savedAccount(in storage: any AccountStorage, defaults: UserDefaults = .standard) -> DiscogsAccount? {
        if !defaults.bool(forKey: installedKey) {
            guard (try? storage.delete()) != nil else { return nil }
            defaults.set(true, forKey: installedKey)
        }
        return storage.load()
    }

    /// True when the account was saved and the client got its token.
    @discardableResult
    func signIn(authorize: DiscogsSignIn.Authorize) async -> Bool {
        guard !isSigningIn else { return false }
        isSigningIn = true
        errorMessage = nil
        defer { isSigningIn = false }
        do {
            guard let account = try await runSignIn(authorize) else { return false }
            try storage.save(account)
            username = account.username
            accessToken = account.accessToken
            await client.setUserToken(account.accessToken)
            return true
        } catch DiscogsError.cancelled {
            return false
        } catch DiscogsError.offline {
            errorMessage = String(localized: "You're offline. Connect to the internet and try again.")
        } catch {
            errorMessage = String(localized: "Could not sign in to Discogs. Try again.")
        }
        return false
    }

    func signOut() async {
        errorMessage = nil
        do {
            try storage.delete()
        } catch {
            errorMessage = String(localized: "Could not sign out. Try again.")
            return
        }
        username = nil
        accessToken = nil
        await client.setUserToken(nil)
    }

    /// Signs out when Discogs refuses the token, such as after the user revoked the app on discogs.com.
    func watchForRejectedTokens() async {
        for await token in client.rejectedTokens where token == accessToken {
            await signOut()
            errorMessage = String(localized: "Discogs ended your session. Sign in again.")
        }
    }
}

#if DEBUG
extension AccountStore {
    /// A store for previews. Its buttons do nothing.
    static func preview(username: String? = nil) -> AccountStore {
        AccountStore(
            account: username.map { DiscogsAccount(username: $0, accessToken: OAuthToken(token: "", secret: "")) },
            storage: KeychainAccountStorage(service: "preview"),
            client: DiscogsClient(credentials: DiscogsCredentials(key: "preview", secret: "preview")),
            signIn: { _ in nil }
        )
    }
}
#endif

