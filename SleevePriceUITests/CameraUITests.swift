import XCTest

final class CameraUITests: XCTestCase {
    @MainActor
    func testCameraShowsGuideHintAndControls() {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures"]
        app.launch()

        XCTAssertTrue(app.otherElements["camera.frameGuide"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["camera.hint"].exists)
        XCTAssertEqual(app.staticTexts["camera.hint"].label, "Cover or barcode")
        for id in ["camera.settings", "camera.typeInstead", "camera.library", "camera.torch", "camera.takePhoto"] {
            XCTAssertTrue(app.buttons[id].exists, "\(id) not found")
        }
    }

    @MainActor
    func testDeniedAccessShowsExplanationAndTypeInsteadOpensSearch() {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures", "-CameraAccessDenied"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Camera access is off"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["camera.denied.openSettings"].exists)
        XCTAssertFalse(app.buttons["camera.takePhoto"].exists)
        app.buttons["camera.denied.typeInstead"].tap()
        XCTAssertTrue(app.staticTexts["searchByText.title"].waitForExistence(timeout: 5))
    }
}
