import XCTest

final class NavigationUITests: XCTestCase {
    private func launch(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures"] + extraArguments
        app.launch()
        return app
    }

    private func tap(_ id: String, in app: XCUIApplication) {
        let element = app.buttons[id]
        XCTAssertTrue(element.waitForExistence(timeout: 5), "\(id) not found")
        element.tap()
    }

    private func expectTitle(_ id: String, in app: XCUIApplication) {
        XCTAssertTrue(app.staticTexts[id].waitForExistence(timeout: 5), "\(id) not visible")
    }

    @MainActor
    func testLaunchShowsCamera() {
        let app = launch()
        expectTitle("camera.title", in: app)
    }

    @MainActor
    func testSearchByTextSheetOpensAndCloses() {
        let app = launch()
        tap("camera.typeInstead", in: app)
        expectTitle("searchByText.title", in: app)
        tap("searchByText.close", in: app)
        XCTAssertTrue(app.staticTexts["camera.title"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["searchByText.title"].exists)
    }

    @MainActor
    func testSettingsFromCameraAndBack() {
        let app = launch()
        tap("camera.settings", in: app)
        expectTitle("settings.title", in: app)
        tap("header.back", in: app)
        expectTitle("camera.title", in: app)
    }

    @MainActor
    func testSettingsFromResultReturnsToResult() {
        let app = launch(extraArguments: ["-FakeRecognizer", "words"])
        tap("camera.takePhoto", in: app)
        tap("confirmSearch.search", in: app)
        tap("pickAlbum.row.0", in: app)
        expectTitle("result.title", in: app)
        tap("result.settings", in: app)
        expectTitle("settings.title", in: app)
        tap("header.back", in: app)
        expectTitle("result.title", in: app)
    }
}
