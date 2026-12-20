import XCTest

final class BarcodeAndPastedTextUITests: XCTestCase {
    @MainActor
    func testBarcodeShowsTheScannedPressingAndPastedTextOpensConfirmSearch() {
        let app = AppLaunch.launch()
        app.openSearchSheet()
        let code = app.textFields["searchByText.code"]
        XCTAssertTrue(code.appears(timeout: 5))
        code.tap()
        code.typeText("602438310364\n")

        let badge = app.otherElements["result.scannedBadge"].exists
            ? app.otherElements["result.scannedBadge"]
            : app.staticTexts["result.scannedBadge"]
        XCTAssertTrue(badge.appears(timeout: 15))
        XCTAssertTrue(badge.label.contains("Barcode found · 602438310364"), badge.label)

        let price = app.staticTexts["result.pressing.20801179.price"]
        XCTAssertTrue(price.appears(timeout: 15))
        XCTAssertEqual(price.label, "from €34 · 5 for sale")
        XCTAssertEqual(app.staticTexts["result.pressing.20801179.heading"].label, "🇺🇸 US · 2021")

        // The scanned pressing sits above the master's first pressing, which is 377554.
        let first = app.staticTexts["result.pressing.377554.heading"]
        XCTAssertTrue(first.appears(timeout: 10))
        XCTAssertLessThan(app.staticTexts["result.pressing.20801179.heading"].frame.minY, first.frame.minY)

        app.tapButton("result.scanAnother")
        app.expectText("camera.title")
        app.openSearchSheet()
        let pasted = app.textFields["searchByText.pastedText"]
        XCTAssertTrue(pasted.appears(timeout: 5))
        pasted.tap()
        pasted.typeText("LET ITBE")
        // Typing brings up the keyboard and the sheet scrolls to make room. Tapping before it stops
        // missed the button on a slow CI runner and left the sheet open.
        let confirm = app.buttons["searchByText.confirmPasted"]
        XCTAssertTrue(confirm.settles(), "The confirm button kept moving")
        confirm.tap()

        app.expectText("confirmSearch.title")
        XCTAssertEqual(app.buttons["confirmSearch.chip.0"].label, "LET ITBE")
        XCTAssertFalse(app.buttons["confirmSearch.chip.1"].exists)
        XCTAssertFalse(app.images["confirmSearch.photo"].exists)
    }
}
