import XCTest

final class SleevePriceUITests: XCTestCase {
    @MainActor
    func testLaunchShowsHomeTitle() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["Sleeve Price"].waitForExistence(timeout: 5))
    }
}
