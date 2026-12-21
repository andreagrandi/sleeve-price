import XCTest

/// Types The Beatles, Let It Be, picks the album and checks the result against the recorded Discogs responses.
final class TypedSearchJourneyTests: XCTestCase {
    private struct Stats {
        let id: Int
        let price: Double?
        let forSale: Int
        let blocked: Bool
    }

    private struct VersionRow {
        let id: Int
        let country: String
        let year: String
        let label: String
        let catalogueNumber: String
        let format: String
    }

    private static let fixtureFolder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("SleevePriceKit/Tests/SleevePriceKitTests/Fixtures/Discogs")

    private static func fixtureBody(_ name: String) throws -> [String: Any] {
        let data = try Data(contentsOf: fixtureFolder.appendingPathComponent(name))
        let file = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        return try XCTUnwrap(file["body"] as? [String: Any])
    }

    private static func firstPage() throws -> [VersionRow] {
        let body = try fixtureBody("masters-24212-versions_format-vinyl_page-1_per-page-50_sort-released_sort-order-asc.json")
        let versions = try XCTUnwrap(body["versions"] as? [[String: Any]])
        return try versions.map { version in
            VersionRow(
                id: try XCTUnwrap(version["id"] as? Int),
                country: try XCTUnwrap(version["country"] as? String),
                year: try XCTUnwrap(version["released"] as? String),
                label: try XCTUnwrap(version["label"] as? String),
                catalogueNumber: try XCTUnwrap(version["catno"] as? String),
                format: try XCTUnwrap(version["format"] as? String)
            )
        }
    }

    /// Nil when nothing was recorded for the pressing or the recorded answer was an error, as the app shows no price then.
    private static func stats(for id: Int) throws -> Stats? {
        let name = "marketplace-stats-\(id)_curr-abbr-eur.json"
        guard FileManager.default.fileExists(atPath: fixtureFolder.appendingPathComponent(name).path) else { return nil }
        let file = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: fixtureFolder.appendingPathComponent(name))) as? [String: Any])
        guard file["status"] as? Int == 200 else { return nil }
        let body = try fixtureBody(name)
        let lowest = body["lowest_price"] as? [String: Any]
        return Stats(
            id: id,
            price: lowest?["value"] as? Double,
            forSale: body["num_for_sale"] as? Int ?? 0,
            blocked: body["blocked_from_sale"] as? Bool ?? false
        )
    }

    /// The app rounds the price up to whole euros and formats it for the current locale.
    private static func fromPrice(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.numberStyle = .currency
        formatter.currencyCode = "EUR"
        formatter.maximumFractionDigits = 0
        return "from " + (formatter.string(from: NSNumber(value: amount.rounded(.up))) ?? "")
    }

    private static func priceLine(for stats: Stats) -> String {
        guard let price = stats.price, stats.forSale > 0, !stats.blocked else { return "None for sale" }
        return "\(fromPrice(price)) · \(stats.forSale) for sale"
    }

    /// The header texts when exactly these pressings have loaded and others have not.
    private static func partialTotals(of rows: some Sequence<VersionRow>) throws -> (headline: String, countLine: String) {
        // Pressings without a recorded 200 answer show no price and add nothing.
        let loaded = try rows.compactMap { try stats(for: $0.id) }
        let forSale = loaded.filter { $0.price != nil && $0.forSale > 0 && !$0.blocked }
        let lowest = try XCTUnwrap(forSale.compactMap(\.price).min())
        let copies = forSale.reduce(0) { $0 + $1.forSale }
        return (fromPrice(lowest), "\(copies) vinyl copies for sale across \(forSale.count) pressings so far")
    }

    @MainActor
    func testTypedSearchShowsRecordedPricesOpensTheListingsLinkAndFiltersByCountry() throws {
        // Expected values come from the recorded responses, so a changed fixture changes them here too.
        let page = try Self.firstPage()
        // With no scrolling the app loads the first four pressings and any further row on screen. How many rows fit
        // depends on the device, so the totals cover the first N pressings for one N. The upper bound proves that
        // the rows the lazy list prepares off screen are not requested.
        let candidates = try (4..<10).map { try Self.partialTotals(of: page.prefix($0)) }

        let app = AppLaunch.launch(arguments: [
            "-RecordOpenedURLs", "-minimumCondition", "Very Good Plus (VG+)", "-shipsFrom", "United Kingdom"
        ])

        app.openSearchSheet()
        let artist = app.textFields["searchByText.artist"]
        let title = app.textFields["searchByText.titleField"]
        let code = app.textFields["searchByText.code"]
        XCTAssertTrue(artist.appears(timeout: 5))
        XCTAssertTrue(title.exists)
        XCTAssertTrue(code.exists)
        XCTAssertEqual(artist.placeholderValue, "The Beatles")
        XCTAssertEqual(title.placeholderValue, "Let It Be")
        XCTAssertEqual(code.placeholderValue, "PCS 7096 or 509996...")
        let searchButton = app.buttons["searchByText.search"]
        XCTAssertTrue(searchButton.exists)
        XCTAssertFalse(searchButton.isEnabled)
        artist.tap()
        artist.typeText("a")
        XCTAssertTrue(searchButton.isEnabled)
        artist.typeText(XCUIKeyboardKey.delete.rawValue)
        XCTAssertFalse(searchButton.isEnabled)

        app.searchByTyping(artist: "The Beatles", title: "Let It Be")
        app.expectText("pickAlbum.title", timeout: 10)
        app.expectNoText("searchByText.title")
        XCTAssertEqual(
            app.staticTexts["pickAlbum.count"].label,
            "10 matches found on Discogs. Tap a release to check prices."
        )
        let albumRow = app.buttons["pickAlbum.row.0"]
        XCTAssertTrue(albumRow.exists)
        XCTAssertTrue(albumRow.staticTexts["Let It Be"].exists)
        XCTAssertTrue(albumRow.staticTexts["The Beatles · 1970"].exists)
        XCTAssertTrue(albumRow.staticTexts["LP, Album, Stereo"].exists)

        app.tapButton("pickAlbum.editSearch")
        XCTAssertTrue(artist.appears(timeout: 5))
        XCTAssertEqual(artist.value as? String, "The Beatles")
        XCTAssertEqual(title.value as? String, "Let It Be")
        code.tap()
        code.typeText("\n")
        let album = app.buttons["pickAlbum.row.0"]
        XCTAssertTrue(album.appears(timeout: 10))
        album.tap()

        let resultTitle = app.staticTexts["result.title"]
        XCTAssertTrue(resultTitle.appears(timeout: 10))
        if resultTitle.label != "Let It Be" {
            let titled = expectation(for: NSPredicate(format: "label == %@", "Let It Be"), evaluatedWith: resultTitle)
            wait(for: [titled], timeout: 10)
        }

        let countLine = app.staticTexts["result.countLine"]
        XCTAssertTrue(countLine.appears(timeout: 15))
        XCTAssertEqual(app.staticTexts["result.artist"].label, "The Beatles")
        XCTAssertTrue(app.staticTexts["result.details"].label.hasPrefix("1970"))

        // Every row on screen above the floating pill has its recorded price.
        let windowBottom = app.windows.firstMatch.frame.maxY
        let pillTop = app.buttons["result.scanAnother"].frame.minY
        XCTAssertLessThan(pillTop, windowBottom)
        var rows: [VersionRow] = []
        for row in page.prefix(10) {
            let prefix = "result.pressing.\(row.id)"
            let heading = app.staticTexts["\(prefix).heading"]
            guard heading.appears(timeout: 10), heading.frame.maxY <= pillTop else { continue }
            rows.append(row)
            let price = app.staticTexts["\(prefix).price"]
            XCTAssertTrue(price.appears(timeout: 10), "No price for \(row.id)")
            let expectedPrice = try Self.stats(for: row.id).map(Self.priceLine(for:)) ?? "Price unavailable"
            XCTAssertEqual(price.label, expectedPrice, "Price of \(row.id)")
            XCTAssertTrue(heading.label.hasSuffix("\(row.country) · \(row.year)"), "Heading of \(row.id)")
            XCTAssertEqual(
                app.staticTexts["\(prefix).detail"].label,
                "\(row.label) · \(row.catalogueNumber) · \(row.format)",
                "Detail of \(row.id)"
            )
        }

        // The count line reaches one of these only after the recorded stats responses have loaded.
        let countLines = candidates.map(\.countLine)
        if !countLines.contains(countLine.label) {
            let loaded = expectation(for: NSPredicate(format: "label IN %@", countLines), evaluatedWith: countLine)
            wait(for: [loaded], timeout: 15)
        }
        let headline = app.staticTexts["result.headline"].label
        XCTAssertTrue(
            candidates.contains { $0.countLine == countLine.label && $0.headline == headline },
            "Unexpected totals: \(headline), \(countLine.label)"
        )
        XCTAssertEqual(
            app.staticTexts["result.note"].label,
            "Lowest price found so far. Shipping not included. Condition not guaranteed."
        )
        XCTAssertTrue(app.buttons["result.attribution"].exists)
        XCTAssertTrue(app.buttons["result.seeListings"].exists)

        let first = try XCTUnwrap(rows.first)
        XCTAssertEqual(first.id, page.first?.id, "The first pressing is not on screen")
        app.buttons["result.pressing.\(first.id)"].tap()
        let opened = app.staticTexts["debug.openedURL"]
        XCTAssertTrue(opened.appears(timeout: 5))
        let components = try XCTUnwrap(URLComponents(string: opened.label))
        XCTAssertEqual(components.host, "www.discogs.com")
        XCTAssertEqual(components.path, "/shop/list")
        // The minimum grade VG+ means every grade from Mint down to it.
        let expectedItems = [
            URLQueryItem(name: "release", value: String(first.id)),
            URLQueryItem(name: "mediaCondition", value: "Mint (M)"),
            URLQueryItem(name: "mediaCondition", value: "Near Mint (NM or M-)"),
            URLQueryItem(name: "mediaCondition", value: "Very Good Plus (VG+)"),
            URLQueryItem(name: "shipsFrom", value: "United Kingdom")
        ]
        XCTAssertEqual(components.queryItems, expectedItems)

        // The filter comes last, because loading another list changes which stats the count line adds up.
        // A tap on a menu item sometimes misses and leaves the menu open, so the choice is tried up to three times.
        let usHeading = app.staticTexts["result.pressing.377554.heading"]
        for _ in 0..<3 {
            let uk = app.buttons["UK"]
            if !uk.exists {
                app.tapButton("result.filter.country", timeout: 15)
            }
            XCTAssertTrue(uk.appears(timeout: 5))
            uk.tap()
            // 377554 is a US pressing, so it disappears once the UK list loads.
            if usHeading.disappears(timeout: 8) { break }
        }
        XCTAssertFalse(usHeading.exists, "The UK filter did not remove the US pressing")
        let headings = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '.heading' AND identifier BEGINSWITH 'result.pressing.'"))
        XCTAssertTrue(headings.firstMatch.appears(timeout: 10))
        XCTAssertGreaterThan(headings.count, 0)
        for index in 0..<headings.count {
            XCTAssertTrue(headings.element(boundBy: index).label.hasPrefix("🇬🇧 UK"), headings.element(boundBy: index).label)
        }

        app.tapButton("result.scanAnother")
        app.expectText("camera.title")
    }
}
