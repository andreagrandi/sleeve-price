import XCTest

final class DiscogsFixtureUITests: XCTestCase {
    @MainActor
    func testCheckScreenShowsResultsFromFixtures() {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures", "-discogsCheck"]
        app.launch()

        XCTAssertTrue(app.staticTexts["discogsCheck.title"].waitForExistence(timeout: 5))
        let result = app.staticTexts["discogsCheck.result.24212"]
        XCTAssertTrue(result.waitForExistence(timeout: 10), "Fixture result not shown")
        XCTAssertEqual(result.label, "The Beatles - Let It Be")
        XCTAssertFalse(app.staticTexts["discogsCheck.error"].exists)
    }
}
