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
        app.buttons["confirmSearch.chip.1"].tap()
        let field = app.textFields["confirmSearch.chipField.1"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        // Puts the cursor at the end so the deletes below clear the whole word.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5)).tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 20))
        field.typeText("zzqx no such record xq\n")
        XCTAssertEqual(app.buttons["confirmSearch.chip.1"].label, "zzqx no such record xq")
        app.buttons["confirmSearch.search"].tap()
        // The fixtures answer the edited words with no results, so the screen stays and says so.
        XCTAssertTrue(app.staticTexts["confirmSearch.message"].waitForExistence(timeout: 10))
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
