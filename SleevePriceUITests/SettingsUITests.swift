import XCTest

@MainActor
final class SettingsUITests: XCTestCase {
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<3 where !element.isHittable { app.swipeUp() }
    }

    @MainActor
    func testSettingsScreensShowTheirContent() {
        let app = AppLaunch.launch()
        app.tapButton("camera.settings", timeout: 10)
        app.expectText("settings.title")

        for id in ["settings.currency", "settings.condition", "settings.shipsFrom", "settings.preferredCountry"] {
            XCTAssertTrue(app.buttons[id].exists, "\(id) missing")
        }
        let group = app.staticTexts["settings.group.discogs"]
        XCTAssertTrue(group.exists)
        XCTAssertEqual(group.label.lowercased(), "when opening discogs")

        XCTAssertTrue(app.buttons["settings.currency"].label.contains("EUR (€)"))
        XCTAssertTrue(app.buttons["settings.condition"].label.hasSuffix("Any"))
        XCTAssertTrue(app.buttons["settings.shipsFrom"].label.hasSuffix("Any"))
        XCTAssertTrue(app.buttons["settings.preferredCountry"].label.hasSuffix("None"))

        XCTAssertTrue(app.buttons["settings.account.signIn"].label.contains("Sign in to Discogs"))

        let note = app.staticTexts["settings.privacyNote"]
        scrollTo(note, in: app)
        XCTAssertTrue(note.exists)
        XCTAssertEqual(note.label, "Photos are processed on your iPhone and never uploaded.")

        app.tapButton("settings.preferredCountry")
        let none = app.buttons["settings.choice.any"]
        XCTAssertTrue(none.appears(timeout: 5))
        XCTAssertTrue(none.isSelected)
        app.tapButton("settings.choice.UK")
        XCTAssertTrue(app.buttons["settings.preferredCountry"].appears(timeout: 5))
        XCTAssertTrue(app.buttons["settings.preferredCountry"].label.hasSuffix("UK"))

        let about = app.buttons["settings.about"]
        scrollTo(about, in: app)
        about.tap()
        app.expectText("about.title")
        // Any version, so a bump in project.pbxproj does not break the test.
        let version = app.staticTexts["about.version"].label
        XCTAssertNotNil(version.range(of: #"^Version \d+(\.\d+)+ \(\d+\)"#, options: .regularExpression), version)
        XCTAssertTrue(app.buttons["about.website"].exists)
        XCTAssertTrue(app.buttons["about.sourceCode"].exists)
        let author = app.buttons["about.author"]
        scrollTo(author, in: app)
        XCTAssertEqual(author.label, "Made with love by Andrea Grandi")

        app.tapButton("about.privacyPolicy")
        let safari = XCUIApplication(bundleIdentifier: "com.apple.SafariViewService")
        // The button is labelled "Close" on current iOS versions and "Done" on older ones.
        XCTAssertTrue(
            safari.buttons["Close"].appears(timeout: 15) || safari.buttons["Done"].exists,
            "Safari view did not appear"
        )
        let close = safari.buttons["Close"].exists ? safari.buttons["Close"] : safari.buttons["Done"]
        close.tap()
        // The About buttons exist under the Safari view, so wait for Safari to go before tapping back.
        XCTAssertTrue(close.disappears(timeout: 10), "Safari view did not close")
        XCTAssertTrue(app.buttons["about.privacyPolicy"].appears(timeout: 10))
        app.tapButton("header.back")
        app.expectText("settings.title")

        let attribution = app.buttons["settings.attribution"]
        scrollTo(attribution, in: app)
        attribution.tap()
        app.expectText("attribution.title")
        XCTAssertTrue(app.staticTexts["attribution.notice"].label.contains("is a trademark of Zink Media, LLC"))
        XCTAssertTrue(app.buttons["attribution.link"].exists)
    }

    @MainActor
    func testSignedInAccountShowsItsUsernameAndSignsOut() {
        let app = AppLaunch.launch(arguments: ["-SignedInAs", "example", "-openSettings"])
        app.expectText("settings.title", timeout: 10)

        let signOut = app.buttons["settings.account.signOut"]
        scrollTo(signOut, in: app)
        let username = app.descendants(matching: .any)["settings.account.username"]
        XCTAssertTrue(username.label.contains("example"))
        XCTAssertFalse(app.buttons["settings.account.signIn"].exists)

        signOut.tap()
        let signIn = app.buttons["settings.account.signIn"]
        XCTAssertTrue(signIn.appears(timeout: 5))
        XCTAssertTrue(signIn.label.contains("Sign in to Discogs"))
        XCTAssertFalse(signOut.exists)
    }
}
