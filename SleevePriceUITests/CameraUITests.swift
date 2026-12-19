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
}
