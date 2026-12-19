import Foundation
import Testing
@testable import SleevePriceKit

struct BarcodeTests {
    @Test func acceptsValidEAN13() {
        #expect(Barcode.normalised("5099902987026") == "5099902987026")
    }

    @Test func rejectsBadCheckDigit() {
        #expect(Barcode.normalised("5099902987027") == nil)
        #expect(Barcode.normalised("077774644625") == nil)
    }

    @Test func rejectsNonDigitsAndWrongLengths() {
        #expect(Barcode.normalised("50999029870X6") == nil)
        #expect(Barcode.normalised("509990298702") == nil)
        #expect(Barcode.normalised("") == nil)
    }

    @Test func upcAAndLeadingZeroEAN13NormaliseTheSame() {
        #expect(Barcode.normalised("077774644624") == "077774644624")
        #expect(Barcode.normalised("0077774644624") == "077774644624")
    }

    @Test func acceptsValidEAN8() {
        #expect(Barcode.normalised("96385074") == "96385074")
    }

    @Test func expandsUPCEToUPCA() {
        #expect(Barcode.normalised("04252614", isUPCE: true) == "042100005264")
        #expect(Barcode.normalised("04252615", isUPCE: true) == nil)
    }

    @Test func eightDigitsStayEAN8UnlessVisionSaysUPCE() {
        #expect(Barcode.normalised("04252614") == nil)
        #expect(Barcode.normalised("96385074", isUPCE: true) == nil)
    }
}

#if targetEnvironment(simulator)
private let runsOnSimulator = true
#else
private let runsOnSimulator = false
#endif

// Vision never returns on the iOS Simulator or on CI virtual machines, so these
// tests run only with `swift test` on a real Mac.
@Suite(.enabled(
    if: !runsOnSimulator && ProcessInfo.processInfo.environment["CI"] == nil,
    "Vision hangs on the Simulator and on CI"
))
struct VisionCoverReaderTests {
    private let reader = VisionCoverReader()

    @Test func readsTwoTextLinesInOrder() async throws {
        let image = SyntheticCover.textImage(lines: ["ABBEY ROAD", "THE BEATLES"])
        let result = try await reader.read(image)
        #expect(result.lines.map(\.text) == ["ABBEY ROAD", "THE BEATLES"])
        #expect(result.barcode == nil)
        #expect(result.lines.allSatisfy { $0.height > 0 && $0.height < 1 && $0.confidence > 0 })
    }

    @Test func readsEAN13Image() async throws {
        let image = SyntheticCover.barcodeImage(code: "5099902987026")
        let result = try await reader.read(image)
        #expect(result.barcode == "5099902987026")
    }

    @Test func readsUPCAImageAsTwelveDigits() async throws {
        let image = SyntheticCover.barcodeImage(code: "0077774644624")
        let result = try await reader.read(image)
        #expect(result.barcode == "077774644624")
    }

    @Test func readsTextAndBarcodeTogether() async throws {
        let image = SyntheticCover.textAndBarcodeImage(
            lines: ["ABBEY ROAD", "THE BEATLES"],
            code: "5099902987026"
        )
        let result = try await reader.read(image)
        #expect(result.lines.map(\.text) == ["ABBEY ROAD", "THE BEATLES"])
        #expect(result.barcode == "5099902987026")
    }
}
