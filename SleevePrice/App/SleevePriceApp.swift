import SleevePriceKit
import SwiftUI

@main
struct SleevePriceApp: App {
    /// One client for the whole app. Credentials are read once at launch.
    let discogsClient = DiscogsClient(credentials: DiscogsCredentials(bundle: .main))

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-componentGallery") {
                ComponentGallery()
            } else {
                RootView()
            }
            #else
            RootView()
            #endif
        }
    }
}
