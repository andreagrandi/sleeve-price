import Foundation
import Observation

/// One search the user typed. A code search keeps only the code.
struct RecentSearch: Codable, Hashable {
    var artist: String?
    var title: String?
    var code: String?
    var date: Date

    /// Text shown in the recent searches list.
    var rowText: String {
        let artist = Self.normalised(artist)
        let title = Self.normalised(title)
        if let artist, let title {
            return "\(artist) – \(title)"
        }
        return artist ?? title ?? Self.normalised(code) ?? ""
    }

    /// Two searches match when their fields are equal ignoring case and surrounding spaces. The date is not compared.
    func matches(_ other: RecentSearch) -> Bool {
        Self.key(artist) == Self.key(other.artist)
            && Self.key(title) == Self.key(other.title)
            && Self.key(code) == Self.key(other.code)
    }

    private static func normalised(_ text: String?) -> String? {
        guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private static func key(_ text: String?) -> String? {
        normalised(text)?.lowercased()
    }
}

/// The last searches the user ran, newest first, kept in UserDefaults on this device.
@Observable
@MainActor
final class RecentSearchesStore {
    static let limit = 10
    static let defaultsKey = "recentSearches"

    private(set) var searches: [RecentSearch]
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.defaultsKey),
           let saved = try? JSONDecoder().decode([RecentSearch].self, from: data) {
            searches = saved
        } else {
            searches = []
        }
    }

    func add(_ search: RecentSearch) {
        searches.removeAll { $0.matches(search) }
        searches.insert(search, at: 0)
        if searches.count > Self.limit {
            searches.removeLast(searches.count - Self.limit)
        }
        save()
    }

    func clear() {
        searches = []
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(searches) else { return }
        defaults.set(data, forKey: Self.defaultsKey)
    }
}
