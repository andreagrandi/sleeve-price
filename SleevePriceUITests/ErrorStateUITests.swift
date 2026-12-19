import XCTest

final class ErrorStateUITests: XCTestCase {
    @MainActor
    func testOfflineResultShowsTheStatusAndTryAgainLoadsIt() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UseDiscogsFixtures", "-DiscogsOffline", "-ResetSettings",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-openResult", "24212"
        ]
        app.launch()
        XCTAssertTrue(app.staticTexts["status.offline"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["status.retry"].isEnabled)
        XCTAssertTrue(app.buttons["result.scanAnother"].exists)
        app.buttons["status.retry"].tap()
        // The fixtures answer the repeated requests, so the result loads.
        XCTAssertTrue(app.staticTexts["result.title"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["status.retry"].exists)
        // Each stats request fails once too, so the header offers its own retry.
        let retryStats = app.buttons["result.retryStats"]
        XCTAssertTrue(retryStats.waitForExistence(timeout: 15))
        retryStats.tap()
        XCTAssertTrue(app.staticTexts["result.headline"].waitForExistence(timeout: 15))
    }
}
