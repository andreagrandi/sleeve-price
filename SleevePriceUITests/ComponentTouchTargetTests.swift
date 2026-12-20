import XCTest

final class ComponentTouchTargetTests: XCTestCase {
    private static let identifiers = [
        "gallery.primaryButton",
        "gallery.secondaryButton",
        "gallery.textButton",
        "gallery.iconButton",
        "wordChip.edit",
        "wordChip.remove",
        "gallery.filterChip",
        "gallery.toggleChip",
        "gallery.twoLineRow",
        "gallery.floatingPill"
    ]

    /// Scrolls down to the element, then back up if it is above the screen.
    @MainActor
    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        let element = app.buttons[identifier].firstMatch
        var swipes = 0
        while !(element.exists && element.isHittable), swipes < 5 {
            app.swipeUp()
            swipes += 1
        }
        swipes = 0
        while !(element.exists && element.isHittable), swipes < 10 {
            app.swipeDown()
            swipes += 1
        }
        return element
    }

    @MainActor
    func testEveryTappableComponentHasAtLeast44PointTouchTargetAndChipActionsAreSeparate() {
        let app = AppLaunch.launch(arguments: ["-componentGallery"])
        for identifier in Self.identifiers {
            let element = element(identifier, in: app)
            XCTAssertTrue(element.appears(timeout: 5), "\(identifier) is missing")
            XCTAssertGreaterThanOrEqual(element.frame.width.rounded(), 44, "\(identifier) is too narrow")
            XCTAssertGreaterThanOrEqual(element.frame.height.rounded(), 44, "\(identifier) is too short")
        }

        let lastAction = app.staticTexts["gallery.lastAction"]
        element("wordChip.edit", in: app).tap()
        XCTAssertEqual(lastAction.label, "edit")
        element("wordChip.remove", in: app).tap()
        XCTAssertEqual(lastAction.label, "remove")
    }
}
