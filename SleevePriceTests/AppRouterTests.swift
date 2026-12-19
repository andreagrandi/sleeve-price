import Testing
@testable import SleevePrice

@MainActor
struct AppRouterTests {
    private let selection = AlbumSelection(masterID: 1, releaseID: nil)

    @Test func scanAnotherEmptiesPathAfterDeepNavigation() {
        let router = AppRouter()
        router.push(.confirmSearch)
        router.push(.pickAlbum([]))
        router.push(.result(selection))
        router.push(.settings)
        router.scanAnother()
        #expect(router.path.isEmpty)
    }

    @Test func scanAnotherClearsOpenSheet() {
        let router = AppRouter()
        router.push(.couldNotRead)
        router.present(.searchByText)
        router.scanAnother()
        #expect(router.sheet == nil)
        #expect(router.path.isEmpty)
    }

    @Test func openSettingsAppendsSettingsRoute() {
        let router = AppRouter()
        router.push(.result(selection))
        router.openSettings()
        #expect(router.path == [.result(selection), .settings])
    }

    @Test func popRemovesLastRoute() {
        let router = AppRouter()
        router.push(.confirmSearch)
        router.push(.pickAlbum([]))
        router.pop()
        #expect(router.path == [.confirmSearch])
    }

    @Test func popOnEmptyPathDoesNothing() {
        let router = AppRouter()
        router.pop()
        #expect(router.path.isEmpty)
    }

    @Test func editSearchFromTextSearchReopensTheSheet() {
        let router = AppRouter()
        router.push(.pickAlbum([]))
        router.editSearch()
        #expect(router.path.isEmpty)
        #expect(router.sheet == .searchByText)
    }

    @Test func editSearchWithEarlierScreenOnlyPopsOne() {
        let router = AppRouter()
        router.push(.confirmSearch)
        router.push(.pickAlbum([]))
        router.editSearch()
        #expect(router.path == [.confirmSearch])
        #expect(router.sheet == nil)
    }

    @Test func presentAndDismissSheet() {
        let router = AppRouter()
        router.present(.searchByText)
        #expect(router.sheet == .searchByText)
        router.dismissSheet()
        #expect(router.sheet == nil)
    }
}
