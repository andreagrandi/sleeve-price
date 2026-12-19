import XCTest

@MainActor
final class SettingsUITests: XCTestCase {
    /// Settings live in the simulator's UserDefaults, so the other UI tests must not inherit a changed value.
    override func tearDown() async throws {
        let app = launch(reset: true)
        _ = app.buttons["camera.settings"].waitForExistence(timeout: 5)
        app.terminate()
        try await super.tearDown()
    }

    @MainActor
    private func launch(reset: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures"] + (reset ? ["-ResetSettings"] : [])
        app.launch()
        return app
    }

    @MainActor
    private func openSettings(in app: XCUIApplication) {
        let button = app.buttons["camera.settings"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        XCTAssertTrue(app.staticTexts["settings.title"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testSettingsShowsTheRowsAndTheDiscogsGroup() {
        let app = launch(reset: true)
        openSettings(in: app)
        for id in ["settings.currency", "settings.condition", "settings.shipsFrom", "settings.preferredCountry"] {
            XCTAssertTrue(app.buttons[id].exists, "\(id) missing")
        }
        let group = app.staticTexts["settings.group.discogs"]
        XCTAssertTrue(group.exists)
        XCTAssertEqual(group.label.lowercased(), "when opening discogs")
    }

    @MainActor
    func testFreshInstallShowsTheDefaults() {
        let app = launch(reset: true)
        openSettings(in: app)
        XCTAssertTrue(app.buttons["settings.currency"].label.contains("EUR (€)"))
        XCTAssertTrue(app.buttons["settings.condition"].label.hasSuffix("Any"))
        XCTAssertTrue(app.buttons["settings.shipsFrom"].label.hasSuffix("Any"))
        XCTAssertTrue(app.buttons["settings.preferredCountry"].label.hasSuffix("None"))
    }

    @MainActor
    func testChangedCurrencyStillShownAfterRelaunch() {
        let first = launch(reset: true)
        openSettings(in: first)
        first.buttons["settings.currency"].tap()
        let gbp = first.buttons["settings.choice.GBP"]
        XCTAssertTrue(gbp.waitForExistence(timeout: 5))
        gbp.tap()
        XCTAssertTrue(first.buttons["settings.currency"].waitForExistence(timeout: 5))
        XCTAssertTrue(first.buttons["settings.currency"].label.contains("GBP"))
        XCUIDevice.shared.press(.home)
        sleep(1)
        first.terminate()

        let app = launch(reset: false)
        openSettings(in: app)
        XCTAssertTrue(app.buttons["settings.currency"].label.contains("GBP"))
    }

    @MainActor
    func testChoiceListMarksTheSelectedValue() {
        let app = launch(reset: true)
        openSettings(in: app)
        app.buttons["settings.preferredCountry"].tap()
        let none = app.buttons["settings.choice.any"]
        XCTAssertTrue(none.waitForExistence(timeout: 5))
        XCTAssertTrue(none.isSelected)
        app.buttons["settings.choice.UK"].tap()
        XCTAssertTrue(app.buttons["settings.preferredCountry"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["settings.preferredCountry"].label.hasSuffix("UK"))
    }
}
