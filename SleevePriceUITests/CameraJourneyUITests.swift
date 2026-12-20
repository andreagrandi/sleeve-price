import XCTest

final class CameraJourneyUITests: XCTestCase {
    /// One launch walks the camera and every state of reading a photo, using one scripted reader answer per shot.
    @MainActor
    func testCameraAndEveryReadingState() {
        let app = AppLaunch.launch(arguments: ["-FakeRecognizer", "slow,nothing,nothing,nothing,barcode"])

        app.expectText("camera.title", timeout: 10)
        XCTAssertTrue(app.otherElements["camera.frameGuide"].appears(timeout: 5))
        XCTAssertEqual(app.staticTexts["camera.hint"].label, "Cover or barcode")
        for id in ["camera.settings", "camera.typeInstead", "camera.library", "camera.torch", "camera.takePhoto"] {
            XCTAssertTrue(app.buttons[id].exists, "\(id) not found")
        }

        app.tapButton("camera.settings")
        app.expectText("settings.title")
        app.tapButton("header.back")
        app.expectText("camera.title")

        app.openSearchSheet()
        app.tapButton("searchByText.close")
        app.expectText("camera.title")
        app.expectNoText("searchByText.title")

        // Shot 1 never finishes reading, so the reading screen stays up until it is cancelled.
        app.takePhoto()
        XCTAssertTrue(app.images["reading.photo"].appears(timeout: 5))
        XCTAssertTrue(app.staticTexts["reading.progress"].exists)
        app.tapButton("reading.cancel")
        app.expectText("camera.title")
        app.expectNoText("reading.progress")

        // Shot 2 reads nothing.
        app.takePhoto()
        app.expectText("couldNotRead.title")
        XCTAssertEqual(app.staticTexts["couldNotRead.title"].label, "Couldn't read this cover")
        XCTAssertTrue(app.staticTexts["No clear text or barcode was detected. Try another angle in brighter light, or type the artist and title instead."].exists)
        XCTAssertTrue(app.buttons["couldNotRead.typeInstead"].exists)
        XCTAssertTrue(app.buttons["couldNotRead.retake"].exists)
        app.tapButton("couldNotRead.typeInstead")
        app.expectText("searchByText.title")
        app.tapButton("searchByText.close")
        app.expectText("camera.title")

        // Shot 3 reads nothing, and retake goes back.
        app.takePhoto()
        app.expectText("couldNotRead.title")
        app.tapButton("couldNotRead.retake")
        app.expectText("camera.title")

        // Shot 4 reads nothing, and the header back button goes back.
        app.takePhoto()
        app.expectText("couldNotRead.title")
        app.tapButton("header.back")
        app.expectText("camera.title")

        // Shot 5 reads a barcode with one match, so the confirm screen is skipped.
        app.takePhoto()
        app.expectText("result.title", timeout: 10)
        XCTAssertFalse(app.staticTexts["confirmSearch.title"].exists)
        app.tapButton("result.scanAnother")
        app.expectText("camera.title")
    }

    @MainActor
    func testDeniedAccessShowsExplanationAndTypeInsteadOpensSearch() {
        let app = AppLaunch.launch(arguments: ["-CameraAccessDenied"])

        XCTAssertTrue(app.staticTexts["Camera access is off"].appears(timeout: 5))
        XCTAssertTrue(app.buttons["camera.denied.openSettings"].exists)
        XCTAssertFalse(app.buttons["camera.takePhoto"].exists)
        app.tapButton("camera.denied.typeInstead")
        app.expectText("searchByText.title")
    }
}
