import Foundation
import SleevePriceKit
import Testing
@testable import SleevePrice

@MainActor
struct SettingsStoreTests {
    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "SettingsStoreTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    @Test func freshStoreHasTheDefaults() {
        withDefaults { defaults in
            let store = SettingsStore(defaults: defaults)
            #expect(store.currency == .eur)
            #expect(store.minimumCondition == nil)
            #expect(store.shipsFrom == nil)
            #expect(store.preferredCountry == nil)
        }
    }

    @Test func valuesSurviveANewStoreOnTheSameDefaults() {
        withDefaults { defaults in
            let store = SettingsStore(defaults: defaults)
            store.setCurrency(.gbp)
            store.setMinimumCondition(.veryGoodPlus)
            store.setShipsFrom("Germany")
            store.setPreferredCountry("UK")

            let reloaded = SettingsStore(defaults: defaults)
            #expect(reloaded.currency == .gbp)
            #expect(reloaded.minimumCondition == .veryGoodPlus)
            #expect(reloaded.shipsFrom == "Germany")
            #expect(reloaded.preferredCountry == "UK")
            #expect(reloaded.listingSettings == ListingSettings(
                currency: .gbp, minimumCondition: .veryGoodPlus, shipsFrom: "Germany"
            ))
        }
    }

    @Test func clearingAValueGoesBackToTheDefault() {
        withDefaults { defaults in
            let store = SettingsStore(defaults: defaults)
            store.setShipsFrom("Germany")
            store.setShipsFrom(nil)
            #expect(SettingsStore(defaults: defaults).shipsFrom == nil)
        }
    }

    @Test func resetRemovesEverySavedValue() {
        withDefaults { defaults in
            let store = SettingsStore(defaults: defaults)
            store.setCurrency(.usd)
            store.setPreferredCountry("US")
            SettingsStore.reset(defaults: defaults)
            let fresh = SettingsStore(defaults: defaults)
            #expect(fresh.currency == .eur)
            #expect(fresh.preferredCountry == nil)
        }
    }
}
