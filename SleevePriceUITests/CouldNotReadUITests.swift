import XCTest

final class CouldNotReadUITests: XCTestCase {
    @MainActor
    private func launchAtCouldNotRead() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures", "-FakeRecognizer", "nothing"]
        app.launch()
        let shutter = app.buttons["camera.takePhoto"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        XCTAssertTrue(app.staticTexts["couldNotRead.title"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    func testShowsTitleMessageAndBothButtons() {
        let app = launchAtCouldNotRead()
        XCTAssertEqual(app.staticTexts["couldNotRead.title"].label, "Couldn't read this cover")
        XCTAssertTrue(app.staticTexts["No clear text or barcode was detected. Try another angle in brighter light, or type the artist and title instead."].exists)
        XCTAssertTrue(app.buttons["couldNotRead.typeInstead"].exists)
        XCTAssertTrue(app.buttons["couldNotRead.retake"].exists)
    }

    @MainActor
    func testTypeInsteadOpensSearchAndClosingShowsCamera() {
        let app = launchAtCouldNotRead()
        app.buttons["couldNotRead.typeInstead"].tap()
        XCTAssertTrue(app.staticTexts["searchByText.title"].waitForExistence(timeout: 5))
        app.buttons["searchByText.close"].tap()
        XCTAssertTrue(app.buttons["camera.takePhoto"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testRetakeReturnsToCamera() {
        let app = launchAtCouldNotRead()
        app.buttons["couldNotRead.retake"].tap()
        XCTAssertTrue(app.buttons["camera.takePhoto"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testBackReturnsToCamera() {
        let app = launchAtCouldNotRead()
        app.buttons["header.back"].tap()
        XCTAssertTrue(app.buttons["camera.takePhoto"].waitForExistence(timeout: 5))
    }
}
