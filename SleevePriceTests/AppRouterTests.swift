import Testing
@testable import SleevePrice

@MainActor
struct AppRouterTests {
    private let selection = ResultSource.master(id: 1, album: nil)
    private let input = ConfirmSearchInput(words: ["Abbey Road"], barcode: nil, photo: nil)

    @Test func scanAnotherEmptiesPathAfterDeepNavigation() {
        let router = AppRouter()
        router.push(.confirmSearch(input))
        router.push(.pickAlbum([], code: nil))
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
        router.push(.confirmSearch(input))
        router.push(.pickAlbum([], code: nil))
        router.pop()
        #expect(router.path == [.confirmSearch(input)])
    }

    @Test func popOnEmptyPathDoesNothing() {
        let router = AppRouter()
        router.pop()
        #expect(router.path.isEmpty)
    }

    @Test func editSearchFromTextSearchReopensTheSheet() {
        let router = AppRouter()
        router.push(.pickAlbum([], code: nil))
        router.editSearch()
        #expect(router.path.isEmpty)
        #expect(router.sheet == .searchByText)
    }

    @Test func editSearchWithEarlierScreenOnlyPopsOne() {
        let router = AppRouter()
        router.push(.confirmSearch(input))
        router.push(.pickAlbum([], code: nil))
        router.editSearch()
        #expect(router.path == [.confirmSearch(input)])
        #expect(router.sheet == nil)
    }

    @Test func presentAndDismissSheet() {
        let router = AppRouter()
        router.present(.searchByText)
        #expect(router.sheet == .searchByText)
        router.dismissSheet()
        #expect(router.sheet == nil)
    }

    @Test func replaceTopSwapsTheLastRouteInOneChange() throws {
        let router = AppRouter()
        router.push(.readingCover(CapturedPhoto(image: try FakeCaptureService.makeImage())))
        router.replaceTop(with: .couldNotRead)
        #expect(router.path == [.couldNotRead])
        router.pop()
        #expect(router.path.isEmpty)
    }

    @Test func replaceTopOnEmptyPathJustPushes() {
        let router = AppRouter()
        router.replaceTop(with: .settings)
        #expect(router.path == [.settings])
    }
}
