import Foundation
import SleevePriceKit
import Testing
@testable import SleevePrice

@MainActor
struct AccountStoreTests {
    private let account = DiscogsAccount(username: "example", accessToken: OAuthToken(token: "tok", secret: "sec"))
    private let storage = KeychainAccountStorage(service: "com.sleeveprice.discogs.tests.\(UUID().uuidString)")

    private func makeStore(
        account: DiscogsAccount? = nil,
        signIn: @escaping AccountStore.SignIn = { _ in nil }
    ) -> AccountStore {
        let client = DiscogsClient(credentials: DiscogsCredentials(key: "k", secret: "s"))
        return AccountStore(account: account, storage: storage, client: client, signIn: signIn)
    }

    @Test func signingInSavesTheAccountAndSigningOutDeletesIt() async {
        let store = makeStore { _ in self.account }

        #expect(await store.signIn { _ in nil })
        #expect(store.username == "example")
        #expect(store.errorMessage == nil)
        #expect(storage.load() == account)

        await store.signOut()
        #expect(store.username == nil)
        #expect(storage.load() == nil)
    }

    @Test func cancellingLeavesTheAppSignedOutWithNoError() async {
        let store = makeStore()

        let signedIn = await store.signIn { _ in nil }

        #expect(!signedIn)
        #expect(store.username == nil)
        #expect(store.errorMessage == nil)
        #expect(!store.isSigningIn)
        #expect(storage.load() == nil)
    }

    @Test func failedSignInShowsAnError() async {
        let store = makeStore { _ throws(DiscogsError) in throw .server(status: 500) }

        let signedIn = await store.signIn { _ in nil }

        #expect(!signedIn)
        #expect(store.username == nil)
        #expect(store.errorMessage == "Could not sign in to Discogs. Try again.")
    }

    @Test func newInstallDeletesTheAccountAnOldInstallLeft() throws {
        let suite = "AccountStoreTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        try storage.save(account)
        #expect(AccountStore.savedAccount(in: storage, defaults: defaults) == nil)

        try storage.save(account)
        #expect(AccountStore.savedAccount(in: storage, defaults: defaults) == account)
        try storage.delete()
    }
}

