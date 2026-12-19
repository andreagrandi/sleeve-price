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

    @MainActor
    func testTypedSearchShowsRecordedPricesAndOpensTheListingsLink() throws {
        // Expected values come from the recorded responses, so a changed fixture changes them here too.
        let page = try Self.firstPage()
        // The app loads stats in batches of ten from the top of the list. With no scrolling, the rows on screen
        // and the ones the lazy list prepares are enough to start a second batch and never a third, so the totals
        // cover the first twenty pressings. Pressings without a recorded 200 answer show no price and add nothing.
        let loadedStats = try page.prefix(2 * 10).compactMap { try Self.stats(for: $0.id) }
        let forSale = loadedStats.filter { $0.price != nil && $0.forSale > 0 && !$0.blocked }
        let lowest = try XCTUnwrap(forSale.compactMap(\.price).min())
        let copies = forSale.reduce(0) { $0 + $1.forSale }
        let expectedHeadline = Self.fromPrice(lowest)
        let expectedCountLine = "\(copies) vinyl copies for sale across \(forSale.count) pressings"

        let app = XCUIApplication()
        app.launchArguments = [
            "-UseDiscogsFixtures", "-ResetSettings", "-ResetRecentSearches", "-RecordOpenedURLs",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
            "-minimumCondition", "Very Good Plus (VG+)", "-shipsFrom", "United Kingdom"
        ]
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
        let album = app.buttons["pickAlbum.row.0"]
        XCTAssertTrue(album.waitForExistence(timeout: 10))
        album.tap()

        // The count line reaches this value only after every recorded stats response has loaded.
        let countLine = app.staticTexts["result.countLine"]
        XCTAssertTrue(countLine.waitForExistence(timeout: 15))
        let loaded = expectation(for: NSPredicate(format: "label == %@", expectedCountLine), evaluatedWith: countLine)
        wait(for: [loaded], timeout: 15)
        XCTAssertEqual(countLine.label, expectedCountLine)
        XCTAssertEqual(app.staticTexts["result.headline"].label, expectedHeadline)

        let rows = Array(page.prefix(3))
        for row in rows {
            let prefix = "result.pressing.\(row.id)"
            let price = app.staticTexts["\(prefix).price"]
            XCTAssertTrue(price.waitForExistence(timeout: 10), "No price for \(row.id)")
            XCTAssertEqual(price.label, Self.priceLine(for: try XCTUnwrap(Self.stats(for: row.id))), "Price of \(row.id)")
            XCTAssertTrue(
                app.staticTexts["\(prefix).heading"].label.hasSuffix("\(row.country) · \(row.year)"),
                "Heading of \(row.id)"
            )
            XCTAssertEqual(
                app.staticTexts["\(prefix).detail"].label,
                "\(row.label) · \(row.catalogueNumber) · \(row.format)",
                "Detail of \(row.id)"
            )
        }

        let first = try XCTUnwrap(rows.first)
        app.buttons["result.pressing.\(first.id)"].tap()
        let opened = app.staticTexts["debug.openedURL"]
        XCTAssertTrue(opened.waitForExistence(timeout: 5))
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
    }
}
