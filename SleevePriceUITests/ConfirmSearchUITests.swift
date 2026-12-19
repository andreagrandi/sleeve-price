import XCTest

final class ConfirmSearchUITests: XCTestCase {
    @MainActor
    private func launchAtConfirmSearch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures", "-FakeRecognizer", "words"]
        app.launch()
        let shutter = app.buttons["camera.takePhoto"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        XCTAssertTrue(app.staticTexts["confirmSearch.title"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    func testShowsPhotoChipsHintRefineFieldAndButtons() {
        let app = launchAtConfirmSearch()
        XCTAssertTrue(app.images["confirmSearch.photo"].exists)
        XCTAssertTrue(app.buttons["confirmSearch.chip.0"].exists)
        XCTAssertTrue(app.buttons["confirmSearch.chip.1"].exists)
        XCTAssertEqual(app.buttons["confirmSearch.chip.0"].label, "THE BEATLES")
        XCTAssertTrue(app.staticTexts["confirmSearch.hint"].exists)
        XCTAssertTrue(app.textFields["confirmSearch.refine"].exists)
        XCTAssertTrue(app.buttons["confirmSearch.search"].exists)
        XCTAssertTrue(app.buttons["confirmSearch.retake"].exists)
        XCTAssertFalse(app.otherElements["confirmSearch.badge"].exists)
    }

    @MainActor
    func testEditingAChipChangesTheChipAndTheSearch() {
        let app = launchAtConfirmSearch()
        // Only the recorded empty search has a fixture, so the first word goes.
        app.buttons["confirmSearch.chip.0.remove"].tap()
        app.buttons["confirmSearch.chip.0"].tap()
        let field = app.textFields["confirmSearch.chipField.0"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        // Puts the cursor at the end so the deletes below clear the whole word.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5)).tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 20))
        field.typeText("zzqx no such record xq\n")
        XCTAssertEqual(app.buttons["confirmSearch.chip.0"].label, "zzqx no such record xq")
        app.buttons["confirmSearch.search"].tap()
        // The fixtures answer the edited words with no results, so the screen says so and offers a way back.
        XCTAssertTrue(app.staticTexts["status.noResults"].waitForExistence(timeout: 10))
        app.buttons["status.editSearch"].tap()
        XCTAssertTrue(app.buttons["confirmSearch.chip.0"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["confirmSearch.chip.0"].label, "zzqx no such record xq")
    }

    @MainActor
    func testOfflineSearchShowsTheStatusAndTryAgainRepeatsIt() {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures", "-DiscogsOffline", "-FakeRecognizer", "words"]
        app.launch()
        let shutter = app.buttons["camera.takePhoto"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        XCTAssertTrue(app.buttons["confirmSearch.search"].waitForExistence(timeout: 5))
        app.buttons["confirmSearch.search"].tap()
        XCTAssertTrue(app.staticTexts["status.offline"].waitForExistence(timeout: 10))
        app.buttons["status.retry"].tap()
        // The retried search succeeds, so the screen moves on to the result.
        XCTAssertTrue(app.staticTexts["confirmSearch.title"].waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testRefineFieldAddsAChip() {
        let app = launchAtConfirmSearch()
        let refine = app.textFields["confirmSearch.refine"]
        refine.tap()
        refine.typeText("Apple\n")
        XCTAssertTrue(app.buttons["confirmSearch.chip.2"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["confirmSearch.chip.2"].label, "Apple")
    }

    @MainActor
    func testSearchIsDisabledWhenNoChipsRemain() {
        let app = launchAtConfirmSearch()
        app.buttons["confirmSearch.chip.1.remove"].tap()
        app.buttons["confirmSearch.chip.0.remove"].tap()
        XCTAssertFalse(app.buttons["confirmSearch.chip.0"].exists)
        XCTAssertFalse(app.buttons["confirmSearch.search"].isEnabled)
    }

    @MainActor
    func testRetakeReturnsToCamera() {
        let app = launchAtConfirmSearch()
        app.buttons["confirmSearch.retake"].tap()
        XCTAssertTrue(app.buttons["camera.takePhoto"].waitForExistence(timeout: 5))
    }
}
