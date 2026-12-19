import Foundation
import Observation
import SleevePriceKit

/// The user's settings, kept in UserDefaults on this device.
@Observable
@MainActor
final class SettingsStore {
    enum Key {
        static let currency = "currency"
        static let minimumCondition = "minimumCondition"
        static let shipsFrom = "shipsFrom"
        static let preferredCountry = "preferredCountry"

        static let all = [currency, minimumCondition, shipsFrom, preferredCountry]
    }

    private(set) var currency: Currency
    /// Nil means any condition.
    private(set) var minimumCondition: MediaCondition?
    /// A Discogs country name. Nil means any location.
    private(set) var shipsFrom: String?
    /// A Discogs country name. Nil means no preference.
    private(set) var preferredCountry: String?

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        currency = defaults.string(forKey: Key.currency).flatMap(Currency.init(rawValue:)) ?? .eur
        minimumCondition = defaults.string(forKey: Key.minimumCondition).flatMap(MediaCondition.init(rawValue:))
        shipsFrom = defaults.string(forKey: Key.shipsFrom)
        preferredCountry = defaults.string(forKey: Key.preferredCountry)
    }

    /// The values the Discogs link builder uses.
    var listingSettings: ListingSettings {
        ListingSettings(currency: currency, minimumCondition: minimumCondition, shipsFrom: shipsFrom)
    }

    func setCurrency(_ value: Currency) {
        currency = value
        defaults.set(value.rawValue, forKey: Key.currency)
    }

    func setMinimumCondition(_ value: MediaCondition?) {
        minimumCondition = value
        save(value?.rawValue, key: Key.minimumCondition)
    }

    func setShipsFrom(_ value: String?) {
        shipsFrom = value
        save(value, key: Key.shipsFrom)
    }

    func setPreferredCountry(_ value: String?) {
        preferredCountry = value
        save(value, key: Key.preferredCountry)
    }

    /// Forgets every saved setting. UI tests use it for a fresh install.
    nonisolated static func reset(defaults: UserDefaults = .standard) {
        Key.all.forEach { defaults.removeObject(forKey: $0) }
    }

    private func save(_ value: String?, key: String) {
        if let value {
            defaults.set(value, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }
}
