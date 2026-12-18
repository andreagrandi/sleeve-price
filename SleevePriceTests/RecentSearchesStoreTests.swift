import Foundation
import Testing
@testable import SleevePrice

@MainActor
struct RecentSearchesStoreTests {
    private func withStore(_ body: (RecentSearchesStore, UserDefaults) -> Void) {
        let name = "RecentSearchesStoreTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(RecentSearchesStore(defaults: defaults), defaults)
    }

    private func search(_ artist: String?, _ title: String? = nil, code: String? = nil) -> RecentSearch {
        RecentSearch(artist: artist, title: title, code: code, date: .now)
    }

    @Test func keepsOnlyTheTenNewestAfterElevenSaves() {
        withStore { store, _ in
            for index in 1...11 {
                store.add(search("Artist \(index)"))
            }
            #expect(store.searches.count == 10)
            #expect(store.searches.first?.artist == "Artist 11")
            #expect(store.searches.last?.artist == "Artist 2")
        }
    }

    @Test func repeatedSearchMovesToTheTopWithoutDuplicate() {
        withStore { store, _ in
            store.add(search("The Beatles", "Let It Be"))
            store.add(search("Pink Floyd", "Animals"))
            store.add(search("  the beatles ", "LET IT BE"))
            #expect(store.searches.count == 2)
            #expect(store.searches[0].artist == "  the beatles ")
            #expect(store.searches[1].artist == "Pink Floyd")
        }
    }

    @Test func searchesSurviveANewStoreOnTheSameDefaults() {
        withStore { store, defaults in
            store.add(search("The Beatles", "Let It Be"))
            #expect(RecentSearchesStore(defaults: defaults).searches.count == 1)
        }
    }

    @Test func clearRemovesEverythingAndPersists() {
        withStore { store, defaults in
            store.add(search("The Beatles"))
            store.clear()
            #expect(store.searches.isEmpty)
            #expect(RecentSearchesStore(defaults: defaults).searches.isEmpty)
        }
    }

    @Test func rowTextFollowsTheFilledFields() {
        #expect(search("The Beatles", "Let It Be").rowText == "The Beatles – Let It Be")
        #expect(search("The Beatles").rowText == "The Beatles")
        #expect(search(nil, "Let It Be").rowText == "Let It Be")
        #expect(search(nil, code: "PCS 7096").rowText == "PCS 7096")
    }
}
