import CoreGraphics
import Foundation
import Testing
@testable import SleevePriceKit
@testable import SleevePrice

struct FakeCoverReaderTests {
    private func image() throws -> CGImage {
        let context = try #require(CGContext(
            data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        return try #require(context.makeImage())
    }

    @Test func aSingleNameIsOneFixture() {
        #expect(FakeCoverReader.fixtures(from: ["app", "-FakeRecognizer", "words"]) == [.words])
    }

    @Test func aCommaSeparatedListKeepsItsOrder() {
        let arguments = ["-FakeRecognizer", "slow,nothing,words,barcode"]
        #expect(FakeCoverReader.fixtures(from: arguments) == [.slow, .nothing, .words, .barcode])
    }

    @Test(arguments: [
        ["-FakeRecognizer", "words,bogus"],
        ["-FakeRecognizer", "bogus"],
        ["-FakeRecognizer", "words,"],
        ["-FakeRecognizer", ""],
        ["-FakeRecognizer"],
        ["-UseDiscogsFixtures"]
    ])
    func anUnknownOrMissingValueMakesTheFlagInvalid(arguments: [String]) {
        #expect(FakeCoverReader.fixtures(from: arguments) == nil)
    }

    @Test func eachReadUsesTheNextFixtureAndTheLastOneRepeats() async throws {
        let reader = FakeCoverReader(fixtures: [.nothing, .barcode, .words])
        let image = try image()
        #expect(try await reader.read(image).lines.isEmpty)
        #expect(try await reader.read(image).barcode == "602438310364")
        #expect(try await reader.read(image).lines.count == 2)
        #expect(try await reader.read(image).lines.count == 2)
    }

    @Test func readersSharingACursorShareTheirPosition() async throws {
        let cursor = FakeCoverReader.Cursor()
        let first = FakeCoverReader(fixtures: [.nothing, .barcode], cursor: cursor)
        let second = FakeCoverReader(fixtures: [.nothing, .barcode], cursor: cursor)
        let image = try image()
        #expect(try await first.read(image).barcode == nil)
        #expect(try await second.read(image).barcode == "602438310364")
    }
}
