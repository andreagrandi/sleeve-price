import XCTest

final class ReadingCoverUITests: XCTestCase {
    private func launch(recognizer: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures", "-FakeRecognizer", recognizer]
        app.launch()
        return app
    }

    @MainActor
    func testSlowReadingShowsPhotoProgressAndCancelReturnsToCamera() {
        let app = launch(recognizer: "slow")
        let shutter = app.buttons["camera.takePhoto"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()

        XCTAssertTrue(app.images["reading.photo"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["reading.progress"].exists)
        let cancel = app.buttons["reading.cancel"]
        XCTAssertTrue(cancel.exists)
        cancel.tap()

        XCTAssertTrue(app.buttons["camera.takePhoto"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["reading.progress"].exists)
    }

    @MainActor
    func testNothingReadGoesToCouldNotRead() {
        let app = launch(recognizer: "nothing")
        let shutter = app.buttons["camera.takePhoto"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()

        XCTAssertTrue(app.staticTexts["couldNotRead.title"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testWordsGoToConfirmSearchAndBackLandsOnCamera() {
        let app = launch(recognizer: "words")
        let shutter = app.buttons["camera.takePhoto"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()

        XCTAssertTrue(app.buttons["confirmSearch.search"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["reading.progress"].exists)
        app.buttons["header.back"].tap()
        XCTAssertTrue(app.buttons["camera.takePhoto"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testBarcodeWithOneMatchSkipsConfirmSearchAndOpensTheResult() {
        let app = launch(recognizer: "barcode")
        let shutter = app.buttons["camera.takePhoto"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()

        XCTAssertTrue(app.staticTexts["result.title"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["confirmSearch.title"].exists)
    }
}
