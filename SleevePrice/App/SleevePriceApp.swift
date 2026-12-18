import SleevePriceKit
import SwiftUI

@main
struct SleevePriceApp: App {
    /// One client for the whole app. Credentials are read once at launch.
    let discogsClient = Self.makeDiscogsClient()

    init() {
        #if DEBUG
        // Runs once at launch. Resetting in a view initialiser would also run on every view update.
        if ProcessInfo.processInfo.arguments.contains("-ResetRecentSearches") {
            UserDefaults.standard.removeObject(forKey: RecentSearchesStore.defaultsKey)
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-componentGallery") {
                ComponentGallery()
            } else if ProcessInfo.processInfo.arguments.contains("-discogsCheck") {
                DiscogsCheckView(client: discogsClient)
            } else {
                RootView(discogsClient: discogsClient)
            }
            #else
            RootView(discogsClient: discogsClient)
            #endif
        }
    }

    private static func makeDiscogsClient() -> DiscogsClient {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-UseDiscogsFixtures") {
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
