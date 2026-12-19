import Foundation

/// The version and build number from the app's Info.plist.
enum AppVersion {
    static let version = value(for: "CFBundleShortVersionString")
    static let build = value(for: "CFBundleVersion")

    private static func value(for key: String) -> String {
        Bundle.main.infoDictionary?[key] as? String ?? "?"
    }
}
