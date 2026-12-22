import SleevePriceKit
import SwiftUI

@main
struct SleevePriceApp: App {
    /// One client for the whole app. Credentials are read once at launch.
    let discogsClient: DiscogsClient
    @State private var settings: SettingsStore
    @State private var account: AccountStore

    init() {
        let (client, account) = Self.makeDiscogs()
        discogsClient = client
        _account = State(initialValue: account)
        #if DEBUG
        // UI tests turn animations off, so each step waits for the screen and not for the transition.
        if ProcessInfo.processInfo.hasFlag("-UITesting") {
            UIView.setAnimationsEnabled(false)
        }
        // Runs once at launch. Resetting in a view initialiser would also run on every view update.
        if ProcessInfo.processInfo.arguments.contains("-ResetRecentSearches") {
            UserDefaults.standard.removeObject(forKey: RecentSearchesStore.defaultsKey)
        }
        if ProcessInfo.processInfo.arguments.contains("-ResetSettings") {
            SettingsStore.reset()
        }
        if ProcessInfo.processInfo.arguments.contains("-SeedRecentSearches") {
            Self.seedRecentSearches()
        }
        #endif
        // Created after the reset, so a fresh install reads the defaults.
        _settings = State(initialValue: SettingsStore())
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-componentGallery") {
                ComponentGallery()
            } else if ProcessInfo.processInfo.arguments.contains("-discogsCheck") {
                DiscogsCheckView(client: discogsClient)
            } else {
                SplashGate {
                    RootView(discogsClient: discogsClient)
                        .environment(settings)
                        .environment(account)
                }
            }
            #else
            SplashGate {
                RootView(discogsClient: discogsClient)
                    .environment(settings)
                    .environment(account)
            }
            #endif
        }
    }

    #if DEBUG
    /// Stores three fictional recent searches, newest first, for the search by text screenshot.
    private static func seedRecentSearches() {
        let now = Date()
        let searches = [
            RecentSearch(artist: "The Velvet Hours", title: "Low Tide Radio", code: nil, date: now),
            RecentSearch(artist: "The Marlow Quintet", title: "Blue Hour Sessions", code: nil, date: now.addingTimeInterval(-60)),
            RecentSearch(artist: "Kessler Ensemble", title: "Signal / Noise", code: nil, date: now.addingTimeInterval(-120))
        ]
        if let data = try? JSONEncoder().encode(searches) {
            UserDefaults.standard.set(data, forKey: RecentSearchesStore.defaultsKey)
        }
    }
    #endif

    /// Builds the client with the saved user token, so the first request is already signed as the user.
    private static func makeDiscogs() -> (DiscogsClient, AccountStore) {
        var credentials = DiscogsCredentials(bundle: .main)
        var session = URLSession.shared
        var storage: any AccountStorage = KeychainAccountStorage()
        #if DEBUG
        let process = ProcessInfo.processInfo
        if process.hasFlag("-UseDiscogsFixtures") {
            FixtureURLProtocol.mode = FixtureURLProtocol.Mode(arguments: process.arguments)
            // The fixture protocol ignores credentials, but the client refuses to send without them.
            credentials = DiscogsCredentials(key: "fixtures", secret: "fixtures")
            session = FixtureURLProtocol.session()
            // Never the real Keychain item: -SignedInAs example starts signed in.
            storage = FixtureAccountStorage(username: process.value(afterFlag: "-SignedInAs"))
        } else if process.hasFlag("-LimitDiscogsGuests") {
            session = GuestLimitURLProtocol.session()
        }
        #endif
        let account = AccountStore.savedAccount(in: storage)
        let client = DiscogsClient(credentials: credentials, userToken: account?.accessToken, session: session)
        let signIn = DiscogsSignIn(credentials: credentials, session: session)
        let store = AccountStore(account: account, storage: storage, client: client) { authorize throws(DiscogsError) in
            try await signIn.run(authorize: authorize)
        }
        return (client, store)
    }
}

#if DEBUG
/// Stands in for the Keychain in UI tests and screenshots, and forgets everything at the next launch.
private struct FixtureAccountStorage: AccountStorage {
    let username: String?

    func load() -> DiscogsAccount? {
        username.map { DiscogsAccount(username: $0, accessToken: OAuthToken(token: "fixtures", secret: "fixtures")) }
    }

    func save(_ account: DiscogsAccount) {}
    func delete() {}
}
#endif
