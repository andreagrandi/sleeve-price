import XCTest

enum AppLaunch {
    /// Launches the app on the recorded Discogs fixtures with a fixed language, the splash and animations off.
    /// Settings and recent searches start empty unless `reset` is false, as in the second launch of a relaunch test.
    @MainActor
    static func launch(reset: Bool = true, arguments: [String] = [], locale: String = "en_US") -> XCUIApplication {
        let app = XCUIApplication()
        let language = locale.prefix(while: { $0 != "_" })
        app.launchArguments = ["-UseDiscogsFixtures", "-UITesting", "-AppleLanguages", "(\(language))", "-AppleLocale", locale]
            + (reset ? ["-ResetSettings", "-ResetRecentSearches"] : [])
            + arguments
        app.launch()
        return app
    }
}

extension XCUIElement {
    // The wait calls poll once a second, so even an element that is already there costs a second.
    // Checking first makes that case free.
    func appears(timeout: TimeInterval) -> Bool {
        exists || waitForExistence(timeout: timeout)
    }

    func disappears(timeout: TimeInterval) -> Bool {
        !exists || waitForNonExistence(timeout: timeout)
    }

    /// Waits until the element stops moving, such as while a scroll view makes room for the keyboard.
    /// On a slow runner a tap computed during that scroll lands where the element was, so nothing happens.
    func settles(timeout: TimeInterval = 5) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        var last = frame
        while Date() < deadline {
            Thread.sleep(forTimeInterval: 0.3)
            let current = frame
            if current == last { return true }
            last = current
        }
        return false
    }
}

extension XCUIApplication {
    /// Taps a button once it exists.
    @MainActor
    func tapButton(_ identifier: String, timeout: TimeInterval = 5, file: StaticString = #filePath, line: UInt = #line) {
        let button = buttons[identifier]
        XCTAssertTrue(button.appears(timeout: timeout), "\(identifier) not found", file: file, line: line)
        button.tap()
    }

    /// Waits for a static text, such as a screen title.
    @MainActor
    func expectText(_ identifier: String, timeout: TimeInterval = 5, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(staticTexts[identifier].appears(timeout: timeout), "\(identifier) not visible", file: file, line: line)
    }

    /// Waits until a static text is gone.
    @MainActor
    func expectNoText(_ identifier: String, timeout: TimeInterval = 5, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(staticTexts[identifier].disappears(timeout: timeout), "\(identifier) still visible", file: file, line: line)
    }

    /// From the camera, opens the search sheet.
    @MainActor
    func openSearchSheet(file: StaticString = #filePath, line: UInt = #line) {
        tapButton("camera.typeInstead", file: file, line: line)
        expectText("searchByText.title", file: file, line: line)
    }

    /// Types the artist and title, then presses return in each field to search.
    @MainActor
    func searchByTyping(artist: String, title: String, file: StaticString = #filePath, line: UInt = #line) {
        let artistField = textFields["searchByText.artist"]
        XCTAssertTrue(artistField.appears(timeout: 5), file: file, line: line)
        artistField.tap()
        artistField.typeText("\(artist)\n")
        textFields["searchByText.titleField"].typeText("\(title)\n")
        textFields["searchByText.code"].typeText("\n")
    }

    /// Takes the shutter photo from the camera.
    @MainActor
    func takePhoto(file: StaticString = #filePath, line: UInt = #line) {
        tapButton("camera.takePhoto", timeout: 10, file: file, line: line)
    }
}
