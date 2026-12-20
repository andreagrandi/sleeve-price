import SleevePriceKit
import SwiftUI

@main
struct SleevePriceApp: App {
    /// One client for the whole app. Credentials are read once at launch.
    let discogsClient = Self.makeDiscogsClient()
    @State private var settings: SettingsStore

    init() {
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
                }
            }
            #else
            SplashGate {
                RootView(discogsClient: discogsClient)
                    .environment(settings)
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

    private static func makeDiscogsClient() -> DiscogsClient {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-UseDiscogsFixtures") {
            FixtureURLProtocol.mode = FixtureURLProtocol.Mode(arguments: ProcessInfo.processInfo.arguments)
            // The fixture protocol ignores credentials, but the client refuses to send without them.
            return DiscogsClient(
                credentials: DiscogsCredentials(key: "fixtures", secret: "fixtures"),
                session: FixtureURLProtocol.session()
            )
        }
        #endif
        return DiscogsClient(credentials: DiscogsCredentials(bundle: .main))
    }
}
