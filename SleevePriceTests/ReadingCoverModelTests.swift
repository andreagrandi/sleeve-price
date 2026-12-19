import CoreGraphics
import Testing
import SleevePriceKit
@testable import SleevePrice

@MainActor
struct ReadingCoverModelTests {
    private struct StubReader: CoverReader {
        let result: Result<RecognitionResult, any Error>

        func read(_ image: CGImage) async throws -> RecognitionResult {
            try result.get()
        }
    }

    /// Waits until cancelled, then reports whether it was.
    private actor Hanging: CoverReader {
        private(set) var wasCancelled = false

        func read(_ image: CGImage) async throws -> RecognitionResult {
            do {
                try await Task.sleep(for: .seconds(3600))
            } catch {
                wasCancelled = true
                throw error
            }
            return RecognitionResult(lines: [], barcode: nil)
        }
    }

    private final class OutcomeLog {
        var outcomes: [ReadingOutcome] = []
    }

    private struct Failure: Error {}

    private func makePhoto() throws -> CapturedPhoto {
        CapturedPhoto(image: try FakeCaptureService.makeImage())
    }

    private func run(_ reader: any CoverReader) async throws -> [ReadingOutcome] {
        let log = OutcomeLog()
        let model = ReadingCoverModel(
            photo: try makePhoto(),
            reader: reader,
            onOutcome: { log.outcomes.append($0) },
            onCancel: {}
        )
        model.start()
        for _ in 0..<200 where log.outcomes.isEmpty {
            try await Task.sleep(for: .milliseconds(10))
        }
        return log.outcomes
    }

    private let titleLines = [
        RecognizedLine(text: "FLEETWOOD MAC", confidence: 0.9, height: 0.08),
        RecognizedLine(text: "RUMOURS", confidence: 0.9, height: 0.06)
    ]

    @Test func wordsGoToConfirm() async throws {
        let outcomes = try await run(StubReader(result: .success(RecognitionResult(lines: titleLines, barcode: nil))))
        #expect(outcomes.count == 1)
        guard case .confirm(let words, let barcode) = outcomes.first else {
            Issue.record("Expected confirm, got \(String(describing: outcomes.first))")
            return
        }
        #expect(!words.isEmpty)
        #expect(barcode == nil)
    }

    @Test func nothingFoundGoesToCouldNotRead() async throws {
        let outcomes = try await run(StubReader(result: .success(RecognitionResult(lines: [], barcode: nil))))
        #expect(outcomes == [.couldNotRead])
    }

    @Test func readerErrorGoesToCouldNotRead() async throws {
        let outcomes = try await run(StubReader(result: .failure(Failure())))
        #expect(outcomes == [.couldNotRead])
    }

    @Test func barcodeOnlyGoesToConfirmWithNoWords() async throws {
        let result = RecognitionResult(lines: [], barcode: "0602537867136")
        let outcomes = try await run(StubReader(result: .success(result)))
        #expect(outcomes == [.confirm(words: [], barcode: "0602537867136")])
    }

    @Test func cancelStopsReadingNeverReportsAndReturnsToCamera() async throws {
        let router = AppRouter()
        let photo = try makePhoto()
        router.push(.readingCover(photo))
        let reader = Hanging()
        let log = OutcomeLog()
        let model = ReadingCoverModel(
            photo: photo,
            reader: reader,
            onOutcome: { log.outcomes.append($0) },
            onCancel: { router.pop() }
        )
        model.start()
        try await Task.sleep(for: .milliseconds(50))
        model.cancel()
        for _ in 0..<200 where await !reader.wasCancelled {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(await reader.wasCancelled)
        #expect(log.outcomes.isEmpty)
        #expect(router.path.isEmpty)
    }

    @Test func lateAnswerAfterCancelDoesNotNavigate() async throws {
        let log = OutcomeLog()
        let model = ReadingCoverModel(
            photo: try makePhoto(),
            reader: StubReader(result: .success(RecognitionResult(lines: titleLines, barcode: nil))),
            onOutcome: { log.outcomes.append($0) },
            onCancel: {}
        )
        model.cancel()
        model.start()
        try await Task.sleep(for: .milliseconds(100))
        #expect(log.outcomes.isEmpty)
    }
}
