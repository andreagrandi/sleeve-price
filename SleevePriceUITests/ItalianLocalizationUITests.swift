import XCTest

@MainActor
final class ItalianLocalizationUITests: XCTestCase {
    func testCameraSettingsAndCountryChoiceUseItalian() {
        let app = AppLaunch.launch(locale: "it_IT")
        app.expectText("camera.hint", timeout: 10)
        XCTAssertEqual(app.staticTexts["camera.hint"].label, "Copertina o codice a barre")
        XCTAssertEqual(app.buttons["camera.takePhoto"].label, "Scatta foto")
        app.tapButton("camera.settings")
        app.expectText("settings.title")
        XCTAssertEqual(app.staticTexts["settings.title"].label, "Impostazioni")
        XCTAssertEqual(app.buttons["settings.account.signIn"].label, "Accedi a Discogs")
        app.tapButton("settings.preferredCountry")
        app.expectText("settings.choice.title")
        XCTAssertEqual(app.staticTexts["settings.choice.title"].label, "Paese preferito")
        app.tapButton("settings.choice.Germany")
        app.expectText("settings.title")
        XCTAssertTrue(app.buttons["settings.preferredCountry"].label.hasSuffix("Germania"))
    }

    func testResultTranslatesCountsAndKeepsTheAlbumTitle() {
        let app = AppLaunch.launch(arguments: ["-openResult", "900000001", "-resultCountry", "UK"], locale: "it_IT")
        app.expectText("result.countLine", timeout: 15)
        XCTAssertEqual(app.staticTexts["result.title"].label, "Low Tide Radio")
        XCTAssertTrue(app.staticTexts["result.headline"].label.hasPrefix("da "))
        XCTAssertTrue(app.staticTexts["result.countLine"].label.contains("in vendita"))
        let country = app.buttons["result.filter.country"]
        XCTAssertEqual(country.label, "Paese di stampa")
        XCTAssertEqual(country.value as? String, "Regno Unito")
        XCTAssertEqual(app.buttons["result.seeListings"].label, "Vedi annunci su Discogs")
    }

    func testRateLimitOffersSignInAndRetryInItalian() {
        let app = AppLaunch.launch(arguments: ["-DiscogsRateLimited", "-openResult", "24212"], locale: "it_IT")
        app.expectText("status.rateLimited", timeout: 15)
        XCTAssertEqual(app.staticTexts["status.rateLimited"].label, "Troppe richieste")
        XCTAssertEqual(app.buttons["status.retry"].label, "Riprova")
        XCTAssertEqual(app.buttons["status.signIn"].label, "Accedi a Discogs")
    }
}
