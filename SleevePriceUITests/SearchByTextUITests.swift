import XCTest

final class SearchByTextUITests: XCTestCase {
    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures"]
        app.launch()
        return app
    }

    @MainActor
    private func openSheet(in app: XCUIApplication) {
        let button = app.buttons["camera.typeInstead"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        XCTAssertTrue(app.staticTexts["searchByText.title"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testSheetShowsFieldsPlaceholdersAndButton() {
        let app = launch()
        openSheet(in: app)
        let artist = app.textFields["searchByText.artist"]
        let title = app.textFields["searchByText.titleField"]
        let code = app.textFields["searchByText.code"]
        XCTAssertTrue(artist.exists)
        XCTAssertTrue(title.exists)
        XCTAssertTrue(code.exists)
        XCTAssertEqual(artist.placeholderValue, "The Beatles")
        XCTAssertEqual(title.placeholderValue, "Let It Be")
        XCTAssertEqual(code.placeholderValue, "PCS 7096 or 509996...")
        XCTAssertTrue(app.buttons["searchByText.search"].exists)
    }

    @MainActor
    func testSearchButtonEnablesAfterTypingInAnyField() {
        let app = launch()
        openSheet(in: app)
        let button = app.buttons["searchByText.search"]
        XCTAssertFalse(button.isEnabled)
        for id in ["searchByText.artist", "searchByText.titleField", "searchByText.code"] {
            let field = app.textFields[id]
            field.tap()
            field.typeText("a")
            XCTAssertTrue(button.isEnabled, "\(id) did not enable the button")
            field.typeText(XCUIKeyboardKey.delete.rawValue)
            XCTAssertFalse(button.isEnabled, "\(id) did not disable the button when cleared")
        }
    }

    @MainActor
    func testReturnOnLastFieldSearchesAndOpensPickAlbum() {
        let app = launch()
        openSheet(in: app)
        let artist = app.textFields["searchByText.artist"]
        artist.tap()
        artist.typeText("The Beatles\n")
        app.textFields["searchByText.titleField"].typeText("Let It Be\n")
        app.textFields["searchByText.code"].typeText("\n")
        XCTAssertTrue(app.staticTexts["pickAlbum.title"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["searchByText.title"].exists)
    }
}

final class RecentSearchesUITests: XCTestCase {
    @MainActor
    private func launch(reset: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures"] + (reset ? ["-ResetRecentSearches"] : [])
        app.launch()
        return app
    }

    @MainActor
    private func openSheet(in app: XCUIApplication) {
        let button = app.buttons["camera.typeInstead"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        XCTAssertTrue(app.staticTexts["searchByText.title"].waitForExistence(timeout: 5))
    }

    /// Sends the app to the background first so UserDefaults is flushed, as it is in real use.
    @MainActor
    private func closeApp(_ app: XCUIApplication) {
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.terminate()
    }

    @MainActor
    private func searchBeatles(in app: XCUIApplication) {
        let artist = app.textFields["searchByText.artist"]
        artist.tap()
        artist.typeText("The Beatles\n")
        app.textFields["searchByText.titleField"].typeText("Let It Be\n")
        app.textFields["searchByText.code"].typeText("\n")
        XCTAssertTrue(app.staticTexts["pickAlbum.title"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testRecentSearchSurvivesRelaunch() {
        let first = launch(reset: true)
        openSheet(in: first)
        searchBeatles(in: first)
        closeApp(first)

        let app = launch(reset: false)
        openSheet(in: app)
        let row = app.buttons["searchByText.recent.0"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertEqual(row.label, "The Beatles – Let It Be")
    }

    @MainActor
    func testTappingRecentSearchReachesPickAlbum() {
        let first = launch(reset: true)
        openSheet(in: first)
        searchBeatles(in: first)
        closeApp(first)

        let app = launch(reset: false)
        openSheet(in: app)
        let row = app.buttons["searchByText.recent.0"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.staticTexts["pickAlbum.title"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testClearEmptiesListAcrossRelaunch() {
        let first = launch(reset: true)
        openSheet(in: first)
        searchBeatles(in: first)
        closeApp(first)

        let second = launch(reset: false)
        openSheet(in: second)
        let clear = second.buttons["searchByText.clearRecent"]
        XCTAssertTrue(clear.waitForExistence(timeout: 5))
        clear.tap()
        XCTAssertFalse(second.buttons["searchByText.recent.0"].exists)
        closeApp(second)

        let app = launch(reset: false)
        openSheet(in: app)
        XCTAssertFalse(app.buttons["searchByText.recent.0"].exists)
        XCTAssertFalse(app.buttons["searchByText.clearRecent"].exists)
    }
}
