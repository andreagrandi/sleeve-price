import XCTest

final class DiscogsFixtureUITests: XCTestCase {
    @MainActor
    func testCheckScreenShowsResultsFromFixtures() {
        let app = AppLaunch.launch(arguments: ["-discogsCheck"])

        XCTAssertTrue(app.staticTexts["discogsCheck.title"].appears(timeout: 5))
        let result = app.staticTexts["discogsCheck.result.24212"]
        XCTAssertTrue(result.appears(timeout: 10), "Fixture result not shown")
        XCTAssertEqual(result.label, "The Beatles - Let It Be")
        XCTAssertFalse(app.staticTexts["discogsCheck.error"].exists)
    }
}
