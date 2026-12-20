import XCTest

/// The only test that launches twice, because it checks what the app keeps in UserDefaults.
final class RelaunchUITests: XCTestCase {
    @MainActor
    func testCurrencyAndRecentSearchSurviveRelaunchAndClearEmptiesTheList() {
        let first = AppLaunch.launch()
        first.tapButton("camera.settings", timeout: 10)
        first.expectText("settings.title")
        first.tapButton("settings.currency")
        first.tapButton("settings.choice.GBP")
        XCTAssertTrue(first.buttons["settings.currency"].appears(timeout: 5))
        XCTAssertTrue(first.buttons["settings.currency"].label.contains("GBP"))
        first.tapButton("header.back")
        first.openSearchSheet()
        first.searchByTyping(artist: "The Beatles", title: "Let It Be")
        first.expectText("pickAlbum.title", timeout: 10)
        // Sends the app to the background first so UserDefaults is flushed, as it is in real use.
        XCUIDevice.shared.press(.home)
        sleep(1)
        first.terminate()

        let app = AppLaunch.launch(reset: false)
        app.tapButton("camera.settings", timeout: 10)
        app.expectText("settings.title")
        XCTAssertTrue(app.buttons["settings.currency"].label.contains("GBP"))
        app.tapButton("header.back")
        app.openSearchSheet()
        let row = app.buttons["searchByText.recent.0"]
        XCTAssertTrue(row.appears(timeout: 5))
        XCTAssertEqual(row.label, "The Beatles – Let It Be")
        XCTAssertTrue(app.buttons["searchByText.clearRecent"].exists)
        row.tap()
        app.expectText("pickAlbum.title", timeout: 10)

        app.tapButton("pickAlbum.editSearch")
        let clear = app.buttons["searchByText.clearRecent"]
        XCTAssertTrue(clear.appears(timeout: 5))
        clear.tap()
        XCTAssertTrue(app.buttons["searchByText.recent.0"].disappears(timeout: 5))
    }
}
