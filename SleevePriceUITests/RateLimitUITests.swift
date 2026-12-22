import XCTest

final class RateLimitUITests: XCTestCase {
    private let message = "Discogs needs a short break. Try again in a minute."

    @MainActor
    func testGuestIsOfferedSignInOnlyAfterTheRateLimit() {
        let app = AppLaunch.launch(arguments: ["-DiscogsRateLimited", "-FakeRecognizer", "words"])

        app.takePhoto()
        app.expectText("confirmSearch.title")
        XCTAssertFalse(app.buttons["status.signIn"].exists)
        app.tapButton("confirmSearch.search")
        // The client retries a 429 once after two seconds.
        app.expectText("status.rateLimited", timeout: 10)

        XCTAssertTrue(app.buttons["status.signIn"].exists)
        XCTAssertTrue(app.buttons["status.signIn"].isEnabled)
        XCTAssertFalse(app.buttons["status.retry"].isEnabled)
        XCTAssertTrue(app.buttons["status.editSearch"].exists)
        attachScreenshot(of: app, named: "rate-limit-guest")
    }

    /// The fixtures answer the sign-in request with a 429 too, so sign-in fails before any web page opens.
    @MainActor
    func testFailedSignInFromTheSearchSheetKeepsTheMessageAndTheWait() {
        let app = AppLaunch.launch(arguments: ["-DiscogsRateLimited"])

        app.openSearchSheet()
        app.searchByTyping(artist: "The Beatles", title: "Let It Be")
        app.expectText("status.rateLimited", timeout: 10)
        app.tapButton("status.signIn")

        app.expectText("status.signInError", timeout: 10)
        XCTAssertTrue(app.staticTexts["status.rateLimited"].exists)
        XCTAssertFalse(app.buttons["status.retry"].isEnabled)
        attachScreenshot(of: app, named: "rate-limit-sheet")
    }

    @MainActor
    func testGuestIsOfferedSignInOnTheResultScreen() {
        let app = AppLaunch.launch(arguments: ["-DiscogsRateLimited", "-openResult", "24212"])

        app.expectText("status.rateLimited", timeout: 15)
        XCTAssertTrue(app.buttons["status.signIn"].isHittable)
        XCTAssertTrue(app.buttons["status.retry"].isHittable)
        attachScreenshot(of: app, named: "rate-limit-result")
    }

    @MainActor
    func testSignedInUserSeesOnlyTheWaitMessage() {
        let app = AppLaunch.launch(arguments: ["-DiscogsRateLimited", "-FakeRecognizer", "words", "-SignedInAs", "example"])

        app.takePhoto()
        app.tapButton("confirmSearch.search")
        app.expectText("status.rateLimited", timeout: 10)

        XCTAssertFalse(app.buttons["status.signIn"].exists)
        XCTAssertTrue(app.staticTexts[message].exists)
    }

    @MainActor
    func testGuestIsOfferedSignInWhenTheBarcodeSearchIsRateLimited() {
        let app = AppLaunch.launch(arguments: ["-DiscogsRateLimited", "-FakeRecognizer", "barcode"])

        app.takePhoto()

        XCTAssertTrue(app.buttons["reading.signIn"].appears(timeout: 15))
        XCTAssertTrue(app.buttons["reading.retry"].exists)
        XCTAssertTrue(app.buttons["reading.cancel"].exists)
        attachScreenshot(of: app, named: "rate-limit-reading")
    }

    @MainActor
    private func attachScreenshot(of app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
