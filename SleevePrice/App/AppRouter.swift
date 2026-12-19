import Foundation
import Observation
import SleevePriceKit

/// A screen pushed onto the navigation stack above the camera.
enum Route: Hashable {
    // Issue #38 adds the words, barcode and photo to this route.
    case confirmSearch
    case readingCover(CapturedPhoto)
    case pickAlbum([SearchResult], code: ScannedCode?)
    case result(ResultSource)
    case settings
    case settingsChoice(SettingsChoice)
    case couldNotRead
    case about
    case discogsAttribution
}

/// A modal screen presented over the navigation stack.
enum Sheet: String, Identifiable {
    case searchByText

    var id: String { rawValue }
}

/// Holds the navigation state so screens and tests can drive it without SwiftUI.
@Observable
@MainActor
final class AppRouter {
    var path: [Route] = []
    var sheet: Sheet?

    func push(_ route: Route) {
        path.append(route)
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    /// Swaps the top screen for another in one change, so Back from the new screen skips the old one.
    func replaceTop(with route: Route) {
        var updated = path
        if !updated.isEmpty { updated.removeLast() }
        updated.append(route)
        path = updated
    }

    func openSettings() {
        push(.settings)
    }

    /// Goes back one screen. When that leaves the camera, the search sheet reopens so the user can change the text.
    func editSearch() {
        pop()
        if path.isEmpty {
            present(.searchByText)
        }
    }

    func scanAnother() {
        path.removeAll()
        sheet = nil
    }

    func present(_ sheet: Sheet) {
        self.sheet = sheet
    }

    func dismissSheet() {
        sheet = nil
    }
}
