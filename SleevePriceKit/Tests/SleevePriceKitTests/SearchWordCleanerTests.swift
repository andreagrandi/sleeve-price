import Foundation
import Testing
@testable import SleevePriceKit

struct SearchWordCleanerTests {
    private func lines(_ texts: [String], height: Double = 0.1) -> [RecognizedLine] {
        texts.map { RecognizedLine(text: $0, confidence: 1, height: height) }
    }

    @Test func dropsEveryNoiseWordInAnyCase() {
        for noise in SearchWordCleaner.noiseWords {
            #expect(SearchWordCleaner.words(from: lines([noise, noise.lowercased(), noise.capitalized])) == [])
        }
    }

    @Test func dropsCatalogueNumberLines() {
        for number in ["PCS 7096", "1C 062-04 433", "AR 34001", "PCS7096"] {
            #expect(SearchWordCleaner.words(from: lines([number, "ABBEY ROAD"])) == ["ABBEY ROAD"])
        }
    }

    @Test func keepsShortNamesThatLookLikeCodes() {
        for name in ["U2", "UB40", "MC5", "1999", "UB 40"] {
            #expect(SearchWordCleaner.words(from: lines([name])) == [name])
        }
    }

    @Test func dropsLongAllDigitLines() {
        #expect(SearchWordCleaner.words(from: lines(["34001"])) == [])
    }

    @Test func dropsOneCharacterLinesAndKeepsTwoCharacterNames() {
        #expect(SearchWordCleaner.words(from: lines(["A", "U2", " X "])) == ["U2"])
    }

    @Test func mergesDuplicatesThatDifferOnlyInCase() {
        #expect(SearchWordCleaner.words(from: lines(["The Beatles", "THE BEATLES", "the beatles"])) == ["The Beatles"])
    }

    @Test func putsTheLargestTextFirstAndKeepsReadingOrderOnTies() {
        let input = [
            RecognizedLine(text: "small", confidence: 1, height: 0.05),
            RecognizedLine(text: "first", confidence: 1, height: 0.08),
            RecognizedLine(text: "second", confidence: 1, height: 0.08),
            RecognizedLine(text: "big", confidence: 1, height: 0.2)
        ]
        #expect(SearchWordCleaner.words(from: input) == ["big", "first", "second", "small"])
    }

    @Test func keepsAtMostSixWords() {
        let texts = (1...9).map { "Word \($0)" }
        #expect(SearchWordCleaner.words(from: lines(texts)).count == 6)
    }

    @Test func dropsSmallPrintOnlyWhenTitleLinesExist() {
        let credits = [RecognizedLine(text: "Paul Chambers", confidence: 1, height: 0.02)]
        let titles = lines(["MILES DAVIS", "Kind of Blue"], height: 0.1)
        #expect(SearchWordCleaner.words(from: titles + credits) == ["MILES DAVIS", "Kind of Blue"])
        let sparse = [RecognizedLine(text: "JONI MITCHELL", confidence: 1, height: 0.028)]
        #expect(SearchWordCleaner.words(from: lines(["BLUE"], height: 0.06) + sparse) == ["BLUE", "JONI MITCHELL"])
    }

    @Test func trimsStrayLogoSymbols() {
        #expect(SearchWordCleaner.words(from: lines(["@ PARLOPHONE"])) == ["PARLOPHONE"])
    }
}

struct OCRFixtureTests {
    private struct Fixture: Decodable {
        let lines: [RecognizedLine]
        let expectedWords: [String]
    }

    private static func fixtureURLs() -> [URL] {
        (Bundle.module.urls(forResourcesWithExtension: "json", subdirectory: "Fixtures/OCR") ?? [])
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private static func load(_ name: String) throws -> Fixture {
        let url = try #require(fixtureURLs().first { $0.lastPathComponent == "\(name).json" })
        return try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
    }

    @Test func fixtureSetCoversAtLeastTenCoversWithText() throws {
        let fixtures = try Self.fixtureURLs().map { try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: $0)) }
        #expect(fixtures.count >= 10)
        #expect(fixtures.filter { !$0.lines.isEmpty }.count >= 10)
    }

    @Test func everyFixtureProducesItsExpectedWords() throws {
        for url in Self.fixtureURLs() {
            let fixture = try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
            let words = SearchWordCleaner.words(from: fixture.lines)
            #expect(words == fixture.expectedWords, "\(url.lastPathComponent)")
        }
    }

    @Test func letItBeKeepsTheTitleWords() throws {
        let words = SearchWordCleaner.words(from: try Self.load("let-it-be").lines)
        #expect(words.first == "LET ITBE")
    }
}
