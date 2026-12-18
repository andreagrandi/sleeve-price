import Foundation

/// Discogs consumer key and secret, read from the app Info.plist.
public struct DiscogsCredentials: Sendable, Equatable {
    static let keyInfoKey = "DiscogsConsumerKey"
    static let secretInfoKey = "DiscogsConsumerSecret"

    public let key: String
    public let secret: String

    public init(key: String, secret: String) {
        self.key = key
        self.secret = secret
    }

    /// Reads the values from a dictionary shaped like an Info.plist.
    /// Missing keys become empty strings.
    public init(infoDictionary: [String: Any]?) {
        self.init(
            key: infoDictionary?[Self.keyInfoKey] as? String ?? "",
            secret: infoDictionary?[Self.secretInfoKey] as? String ?? ""
        )
    }

    public init(bundle: Bundle) {
        self.init(infoDictionary: bundle.infoDictionary)
    }

    /// True when either value is blank or still an unresolved build setting.
    public var isEmpty: Bool {
        Self.isBlank(key) || Self.isBlank(secret)
    }

    private static func isBlank(_ value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || trimmed.hasPrefix("$(")
    }
}
