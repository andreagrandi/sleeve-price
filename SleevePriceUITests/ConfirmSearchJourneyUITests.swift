import XCTest

final class ConfirmSearchJourneyUITests: XCTestCase {
    @MainActor
    func testConfirmSearchChipsEditingAndRoutesBack() {
        let app = AppLaunch.launch(arguments: ["-FakeRecognizer", "words"])

        app.takePhoto()
        app.expectText("confirmSearch.title")
        XCTAssertTrue(app.images["confirmSearch.photo"].exists)
        XCTAssertTrue(app.buttons["confirmSearch.chip.0"].exists)
        XCTAssertTrue(app.buttons["confirmSearch.chip.1"].exists)
        XCTAssertEqual(app.buttons["confirmSearch.chip.0"].label, "THE BEATLES")
        XCTAssertTrue(app.staticTexts["confirmSearch.hint"].exists)
        XCTAssertTrue(app.textFields["confirmSearch.refine"].exists)
        XCTAssertTrue(app.buttons["confirmSearch.search"].exists)
        XCTAssertTrue(app.buttons["confirmSearch.retake"].exists)
        XCTAssertFalse(app.otherElements["confirmSearch.badge"].exists)

        let refine = app.textFields["confirmSearch.refine"]
        refine.tap()
        refine.typeText("Apple\n")
        XCTAssertTrue(app.buttons["confirmSearch.chip.2"].appears(timeout: 5))
        XCTAssertEqual(app.buttons["confirmSearch.chip.2"].label, "Apple")

        // Only the recorded empty search has a fixture, so the extra chip and the first word go.
        app.tapButton("confirmSearch.chip.2.remove")
        app.tapButton("confirmSearch.chip.0.remove")
        app.tapButton("confirmSearch.chip.0")
        let field = app.textFields["confirmSearch.chipField.0"]
        XCTAssertTrue(field.appears(timeout: 5))
        // Puts the cursor at the end so the deletes below clear the whole word.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5)).tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 20))
        field.typeText("zzqx no such record xq\n")
        XCTAssertEqual(app.buttons["confirmSearch.chip.0"].label, "zzqx no such record xq")
        app.tapButton("confirmSearch.search")
        // The fixtures answer the edited words with no results, so the screen says so and offers a way back.
        app.expectText("status.noResults", timeout: 10)
        app.tapButton("status.editSearch")
        XCTAssertTrue(app.buttons["confirmSearch.chip.0"].appears(timeout: 5))
        XCTAssertEqual(app.buttons["confirmSearch.chip.0"].label, "zzqx no such record xq")

        app.tapButton("confirmSearch.chip.0.remove")
        XCTAssertTrue(app.buttons["confirmSearch.chip.0"].disappears(timeout: 5))
        XCTAssertFalse(app.buttons["confirmSearch.search"].isEnabled)

        app.tapButton("confirmSearch.retake")
        app.expectText("camera.title")

        app.takePhoto()
        app.expectText("confirmSearch.title")
        app.expectNoText("reading.progress")
        app.tapButton("header.back")
        app.expectText("camera.title")

        app.takePhoto()
        app.tapButton("confirmSearch.search")
        app.tapButton("pickAlbum.row.0", timeout: 10)
        app.expectText("result.title", timeout: 10)
        app.tapButton("result.settings")
        app.expectText("settings.title")
        app.tapButton("header.back")
        app.expectText("result.title")
    }

    @MainActor
    func testOfflineSearchAndResultShowTheStatusAndTryAgainLoadsThem() {
        let app = AppLaunch.launch(arguments: ["-DiscogsOffline", "-FakeRecognizer", "words"])

        app.takePhoto()
        app.tapButton("confirmSearch.search")
        app.expectText("status.offline", timeout: 10)
        app.tapButton("status.retry")
        // The retried search succeeds, so the screen moves on.
        app.expectNoText("confirmSearch.title", timeout: 10)

        // The master and each stats request fail once as well, so the result shows its own offline state.
        app.tapButton("pickAlbum.row.0", timeout: 10)
        app.expectText("status.offline", timeout: 10)
        XCTAssertTrue(app.buttons["status.retry"].isEnabled)
        XCTAssertTrue(app.buttons["result.scanAnother"].exists)
        app.tapButton("status.retry")
        // The fixtures answer the repeated requests, so the result loads.
        app.expectText("result.title", timeout: 15)
        XCTAssertTrue(app.buttons["status.retry"].disappears(timeout: 5))
        // Each stats request fails once too, so the header offers its own retry.
        app.tapButton("result.retryStats", timeout: 15)
        app.expectText("result.headline", timeout: 15)
    }
}
