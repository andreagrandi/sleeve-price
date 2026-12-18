import Foundation

/// Keeps successful response bodies for the app session, keyed by the full request URL.
actor ResponseCache {
    private var entries: [String: Data] = [:]

    func data(for key: String) -> Data? {
        entries[key]
    }

    func store(_ data: Data, for key: String) {
        entries[key] = data
    }
}
