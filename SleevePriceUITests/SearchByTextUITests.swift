import XCTest

final class SearchByTextUITests: XCTestCase {
    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures"]
        app.launch()
        return app
    }

    @MainActor
    private func openSheet(in app: XCUIApplication) {
        let button = app.buttons["camera.typeInstead"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        XCTAssertTrue(app.staticTexts["searchByText.title"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testSheetShowsFieldsPlaceholdersAndButton() {
        let app = launch()
        openSheet(in: app)
        let artist = app.textFields["searchByText.artist"]
        let title = app.textFields["searchByText.titleField"]
        let code = app.textFields["searchByText.code"]
        XCTAssertTrue(artist.exists)
        XCTAssertTrue(title.exists)
        XCTAssertTrue(code.exists)
        XCTAssertEqual(artist.placeholderValue, "The Beatles")
        XCTAssertEqual(title.placeholderValue, "Let It Be")
        XCTAssertEqual(code.placeholderValue, "PCS 7096 or 509996...")
        XCTAssertTrue(app.buttons["searchByText.search"].exists)
    }

    @MainActor
    func testSearchButtonEnablesAfterTypingInAnyField() {
        let app = launch()
        openSheet(in: app)
        let button = app.buttons["searchByText.search"]
        XCTAssertFalse(button.isEnabled)
        for id in ["searchByText.artist", "searchByText.titleField", "searchByText.code"] {
            let field = app.textFields[id]
            field.tap()
            field.typeText("a")
            XCTAssertTrue(button.isEnabled, "\(id) did not enable the button")
            field.typeText(XCUIKeyboardKey.delete.rawValue)
            XCTAssertFalse(button.isEnabled, "\(id) did not disable the button when cleared")
        }
    }

    @MainActor
    func testReturnOnLastFieldSearchesAndOpensPickAlbum() {
        let app = launch()
        openSheet(in: app)
        let artist = app.textFields["searchByText.artist"]
        artist.tap()
        artist.typeText("The Beatles\n")
        app.textFields["searchByText.titleField"].typeText("Let It Be\n")
        app.textFields["searchByText.code"].typeText("\n")
        XCTAssertTrue(app.staticTexts["pickAlbum.title"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["searchByText.title"].exists)
    }
}

final class RecentSearchesUITests: XCTestCase {
    @MainActor
    private func launch(reset: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures"] + (reset ? ["-ResetRecentSearches"] : [])
        app.launch()
        return app
    }

    @MainActor
    private func openSheet(in app: XCUIApplication) {
        let button = app.buttons["camera.typeInstead"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        XCTAssertTrue(app.staticTexts["searchByText.title"].waitForExistence(timeout: 5))
    }

    /// Sends the app to the background first so UserDefaults is flushed, as it is in real use.
    @MainActor
    private func closeApp(_ app: XCUIApplication) {
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.terminate()
    }

    @MainActor
    private func searchBeatles(in app: XCUIApplication) {
        let artist = app.textFields["searchByText.artist"]
        artist.tap()
        artist.typeText("The Beatles\n")
        app.textFields["searchByText.titleField"].typeText("Let It Be\n")
        app.textFields["searchByText.code"].typeText("\n")
        XCTAssertTrue(app.staticTexts["pickAlbum.title"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testRecentSearchSurvivesRelaunch() {
        let first = launch(reset: true)
        openSheet(in: first)
        searchBeatles(in: first)
        closeApp(first)

        let app = launch(reset: false)
        openSheet(in: app)
        let row = app.buttons["searchByText.recent.0"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertEqual(row.label, "The Beatles – Let It Be")
    }

    @MainActor
    func testTappingRecentSearchReachesPickAlbum() {
        let first = launch(reset: true)
        openSheet(in: first)
        searchBeatles(in: first)
        closeApp(first)

        let app = launch(reset: false)
        openSheet(in: app)
        let row = app.buttons["searchByText.recent.0"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.staticTexts["pickAlbum.title"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testClearEmptiesListAcrossRelaunch() {
        let first = launch(reset: true)
        openSheet(in: first)
        searchBeatles(in: first)
        closeApp(first)

        let second = launch(reset: false)
        openSheet(in: second)
        let clear = second.buttons["searchByText.clearRecent"]
        XCTAssertTrue(clear.waitForExistence(timeout: 5))
        clear.tap()
        XCTAssertFalse(second.buttons["searchByText.recent.0"].exists)
        closeApp(second)

        let app = launch(reset: false)
        openSheet(in: app)
        XCTAssertFalse(app.buttons["searchByText.recent.0"].exists)
        XCTAssertFalse(app.buttons["searchByText.clearRecent"].exists)
    }
}

final class PickAlbumUITests: XCTestCase {
    @MainActor
    private func reachPickAlbum() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures", "-ResetSettings", "-ResetRecentSearches"]
        app.launch()
        let typeInstead = app.buttons["camera.typeInstead"]
        XCTAssertTrue(typeInstead.waitForExistence(timeout: 5))
        typeInstead.tap()
        let artist = app.textFields["searchByText.artist"]
        XCTAssertTrue(artist.waitForExistence(timeout: 5))
        artist.tap()
        artist.typeText("The Beatles\n")
        app.textFields["searchByText.titleField"].typeText("Let It Be\n")
        app.textFields["searchByText.code"].typeText("\n")
        XCTAssertTrue(app.staticTexts["pickAlbum.title"].waitForExistence(timeout: 10))
        return app
    }

    @MainActor
    func testShowsCountLineAndRowDetails() {
        let app = reachPickAlbum()
        let count = app.staticTexts["pickAlbum.count"]
        XCTAssertEqual(count.label, "10 matches found on Discogs. Tap a release to check prices.")
        let row = app.buttons["pickAlbum.row.0"]
        XCTAssertTrue(row.exists)
        XCTAssertTrue(row.staticTexts["Let It Be"].exists)
        XCTAssertTrue(row.staticTexts["The Beatles · 1970"].exists)
        XCTAssertTrue(row.staticTexts["LP, Album, Stereo"].exists)
    }

    @MainActor
    func testTappingARowOpensThatMastersResult() {
        let app = reachPickAlbum()
        app.buttons["pickAlbum.row.0"].tap()
        let title = app.staticTexts["result.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        let loaded = expectation(for: NSPredicate(format: "label == %@", "Let It Be"), evaluatedWith: title)
        wait(for: [loaded], timeout: 10)
    }

    @MainActor
    func testEditSearchReturnsToTheSheetWithValuesKept() {
        let app = reachPickAlbum()
        app.buttons["pickAlbum.editSearch"].tap()
        let artist = app.textFields["searchByText.artist"]
        XCTAssertTrue(artist.waitForExistence(timeout: 5))
        XCTAssertEqual(artist.value as? String, "The Beatles")
        XCTAssertEqual(app.textFields["searchByText.titleField"].value as? String, "Let It Be")
    }
}

final class PressingsUITests: XCTestCase {
    @MainActor
    func testPressingRowsShowDetailsAndRecordedPriceLine() {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures", "-ResetSettings", "-ResetRecentSearches", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        app.buttons["camera.typeInstead"].tap()
        let artist = app.textFields["searchByText.artist"]
        XCTAssertTrue(artist.waitForExistence(timeout: 5))
        artist.tap()
        artist.typeText("The Beatles\n")
        app.textFields["searchByText.titleField"].typeText("Let It Be\n")
        app.textFields["searchByText.code"].typeText("\n")
        let row = app.buttons["pickAlbum.row.0"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()

        let price = app.staticTexts["result.pressing.377554.price"]
        XCTAssertTrue(price.waitForExistence(timeout: 15))
        XCTAssertEqual(price.label, "from €9 · 217 for sale")
        XCTAssertEqual(app.staticTexts["result.pressing.377554.heading"].label, "🇺🇸 US · 1970")
        XCTAssertEqual(
            app.staticTexts["result.pressing.377554.detail"].label,
            "Apple Records · AR 34001 · LP, Album, Stereo"
        )
        XCTAssertEqual(app.staticTexts["result.pressing.461415.price"].label, "from €4 · 134 for sale")
        XCTAssertEqual(app.staticTexts["result.pressing.461415.heading"].label, "🇬🇧 UK · 1970")
    }
}

final class ResultHeaderUITests: XCTestCase {
    @MainActor
    private func launchResult() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UseDiscogsFixtures", "-ResetSettings", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-openResult", "24212"
        ]
        app.launch()
        return app
    }

    @MainActor
    func testHeaderShowsLowestPriceAndCountsFromLoadedStats() {
        let app = launchResult()
        let headline = app.staticTexts["result.headline"]
        XCTAssertTrue(headline.waitForExistence(timeout: 15))
        // Lowest of the first ten pressings is 3.00 EUR (1125105), so the headline is "from €3".
        // The count line adds up every pressing loaded so far, and more rows can load while the screen is visible,
        // so only its shape is checked here. The totals are covered by unit tests.
        XCTAssertEqual(headline.label, "from €3")
        let countLine = app.staticTexts["result.countLine"].label
        XCTAssertTrue(countLine.contains(" vinyl copies for sale across "), countLine)
        XCTAssertTrue(countLine.hasSuffix(" pressings"), countLine)
        XCTAssertEqual(app.staticTexts["result.artist"].label, "The Beatles")
        XCTAssertEqual(app.staticTexts["result.title"].label, "Let It Be")
        XCTAssertTrue(app.staticTexts["result.details"].label.hasPrefix("1970"))
        XCTAssertEqual(
            app.staticTexts["result.note"].label,
            "Lowest listed price. Shipping not included. Condition not guaranteed."
        )
        XCTAssertTrue(app.buttons["result.attribution"].exists)
        XCTAssertTrue(app.buttons["result.seeListings"].exists)
    }

    @MainActor
    func testScanAnotherReturnsToTheCamera() {
        let app = launchResult()
        let pill = app.buttons["result.scanAnother"]
        XCTAssertTrue(pill.waitForExistence(timeout: 10))
        pill.tap()
        XCTAssertTrue(app.staticTexts["camera.title"].waitForExistence(timeout: 5))
    }
}

final class PressingFiltersUITests: XCTestCase {
    @MainActor
    func testPickingACountryShowsOnlyPressingsFromIt() {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures", "-ResetSettings", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-openResult", "24212"]
        app.launch()

        let country = app.buttons["result.filter.country"]
        XCTAssertTrue(country.waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["result.pressing.377554.heading"].waitForExistence(timeout: 15))
        country.tap()
        let uk = app.buttons["UK"]
        XCTAssertTrue(uk.waitForExistence(timeout: 5))
        uk.tap()

        // 377554 is a US pressing, so it disappears once the UK list loads.
        let gone = expectation(
            for: NSPredicate(format: "exists == false"),
            evaluatedWith: app.staticTexts["result.pressing.377554.heading"]
        )
        wait(for: [gone], timeout: 15)
        let headings = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '.heading' AND identifier BEGINSWITH 'result.pressing.'"))
        XCTAssertTrue(headings.firstMatch.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(headings.count, 0)
        for index in 0..<headings.count {
            XCTAssertTrue(headings.element(boundBy: index).label.hasPrefix("🇬🇧 UK"), headings.element(boundBy: index).label)
        }
    }
}

final class ScannedPressingUITests: XCTestCase {
    @MainActor
    func testBarcodeSearchShowsTheScannedPressingFirstWithABadge() {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures", "-ResetSettings", "-ResetRecentSearches", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        app.buttons["camera.typeInstead"].tap()
        let code = app.textFields["searchByText.code"]
        XCTAssertTrue(code.waitForExistence(timeout: 5))
        code.tap()
        code.typeText("602438310364\n")

        let badge = app.otherElements["result.scannedBadge"].exists
            ? app.otherElements["result.scannedBadge"]
            : app.staticTexts["result.scannedBadge"]
        XCTAssertTrue(badge.waitForExistence(timeout: 15))
        XCTAssertTrue(badge.label.contains("Barcode found · 602438310364"), badge.label)

        let price = app.staticTexts["result.pressing.20801179.price"]
        XCTAssertTrue(price.waitForExistence(timeout: 15))
        XCTAssertEqual(price.label, "from €34 · 5 for sale")
        XCTAssertEqual(app.staticTexts["result.pressing.20801179.heading"].label, "🇺🇸 US · 2021")

        // The scanned pressing sits above the master's first pressing, which is 377554.
        let first = app.staticTexts["result.pressing.377554.heading"]
        XCTAssertTrue(first.waitForExistence(timeout: 10))
        XCTAssertLessThan(app.staticTexts["result.pressing.20801179.heading"].frame.minY, first.frame.minY)
    }
}

final class OpenListingsUITests: XCTestCase {
    @MainActor
    func testTappingAPressingOpensASafariViewAndDoneReturnsToTheResult() {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures", "-ResetSettings", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-openResult", "24212"]
        app.launch()

        let row = app.buttons["result.pressing.377554"]
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        row.tap()

        let safari = XCUIApplication(bundleIdentifier: "com.apple.SafariViewService")
        // The button is labelled "Close" on current iOS versions and "Done" on older ones.
        XCTAssertTrue(
            safari.buttons["Close"].waitForExistence(timeout: 15) || safari.buttons["Done"].exists,
            "Safari view did not appear"
        )
        let close = safari.buttons["Close"].exists ? safari.buttons["Close"] : safari.buttons["Done"]
        close.tap()

        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.isHittable)
    }
}

final class PastedTextUITests: XCTestCase {
    @MainActor
    func testPastedLetItBeTextOpensConfirmSearchWithItsWordsAndNoPhoto() {
        let app = XCUIApplication()
        app.launchArguments = ["-UseDiscogsFixtures", "-ResetRecentSearches"]
        app.launch()
        let typeInstead = app.buttons["camera.typeInstead"]
        XCTAssertTrue(typeInstead.waitForExistence(timeout: 5))
        typeInstead.tap()

        let field = app.textFields["searchByText.pastedText"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("LET ITBE")
        app.buttons["searchByText.confirmPasted"].tap()

        XCTAssertTrue(app.staticTexts["confirmSearch.title"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["confirmSearch.chip.0"].label, "LET ITBE")
        XCTAssertFalse(app.buttons["confirmSearch.chip.1"].exists)
        XCTAssertFalse(app.images["confirmSearch.photo"].exists)
    }
}
