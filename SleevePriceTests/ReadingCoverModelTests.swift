import CoreGraphics
import Foundation
import Testing
@testable import SleevePriceKit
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

    /// Records every query and answers with the next scripted response.
    private final class SearchSpy: @unchecked Sendable {
        private let lock = NSLock()
        private var responses: [Result<[SearchResult], DiscogsError>]
        private var recorded: [SearchQuery] = []

        init(_ responses: Result<[SearchResult], DiscogsError>...) {
            self.responses = responses
        }

        var queries: [SearchQuery] { lock.withLock { recorded } }

        var search: ReadingCoverModel.Search {
            { [self] query throws(DiscogsError) in
                let response = lock.withLock { () -> Result<[SearchResult], DiscogsError> in
                    recorded.append(query)
                    return responses.count > 1 ? responses.removeFirst() : (responses.first ?? .success([]))
                }
                return try response.get()
            }
        }
    }

    private final class OutcomeLog {
        var outcomes: [ReadingOutcome] = []
    }

    private let barcode = "0602438310364"

    private let titleLines = [
        RecognizedLine(text: "THE BEATLES", confidence: 0.9, height: 0.08),
        RecognizedLine(text: "LET IT BE", confidence: 0.9, height: 0.06)
    ]

    private func makePhoto() throws -> CapturedPhoto {
        CapturedPhoto(image: try FakeCaptureService.makeImage())
    }

    private static func release(id: Int, masterID: Int?) -> SearchResult {
        SearchResult(
            id: id, type: "release", masterID: masterID, artist: "The Beatles", title: "Let It Be",
            year: 1970, thumbURL: nil, coverURL: nil, formats: ["Vinyl"], labels: [], catalogueNumber: nil, country: nil
        )
    }

    private func makeModel(
        _ reader: any CoverReader,
        search: SearchSpy = SearchSpy(),
        log: OutcomeLog = OutcomeLog(),
        onCancel: @escaping @MainActor () -> Void = {}
    ) throws -> ReadingCoverModel {
        ReadingCoverModel(
            photo: try makePhoto(),
            reader: reader,
            search: search.search,
            onOutcome: { log.outcomes.append($0) },
            onCancel: onCancel
        )
    }

    private func run(
        _ recognition: RecognitionResult,
        search: SearchSpy = SearchSpy()
    ) async throws -> [ReadingOutcome] {
        let log = OutcomeLog()
        let model = try makeModel(StubReader(result: .success(recognition)), search: search, log: log)
        model.start()
        for _ in 0..<200 where log.outcomes.isEmpty && model.status == nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        return log.outcomes
    }

    @Test func wordsWithoutBarcodeGoToConfirmWithoutASearch() async throws {
        let search = SearchSpy()
        let outcomes = try await run(RecognitionResult(lines: titleLines, barcode: nil), search: search)
        guard case .confirm(let words, let code) = outcomes.first else {
            Issue.record("Expected confirm, got \(String(describing: outcomes.first))")
            return
        }
        #expect(!words.isEmpty)
        #expect(code == nil)
        #expect(search.queries.isEmpty)
    }

    @Test func nothingFoundGoesToCouldNotRead() async throws {
        let outcomes = try await run(RecognitionResult(lines: [], barcode: nil))
        #expect(outcomes == [.couldNotRead])
    }

    @Test func readerErrorGoesToCouldNotRead() async throws {
        struct Failure: Error {}
        let log = OutcomeLog()
        let model = try makeModel(StubReader(result: .failure(Failure())), log: log)
        model.start()
        try await Task.sleep(for: .milliseconds(100))
        #expect(log.outcomes == [.couldNotRead])
    }

    @Test func oneReleaseOpensTheResultWithThatPressingFirst() async throws {
        let release = Self.release(id: 20801179, masterID: 24212)
        let search = SearchSpy(.success([release]))
        let outcomes = try await run(RecognitionResult(lines: titleLines, barcode: barcode), search: search)
        #expect(outcomes == [.result(.scannedRelease(release: release, code: .barcode(barcode)))])
        #expect(search.queries == [.barcode(barcode)])
    }

    @Test func severalReleasesFromDifferentMastersOpenPickAlbum() async throws {
        let first = Self.release(id: 1, masterID: 10)
        let second = Self.release(id: 2, masterID: 20)
        let outcomes = try await run(
            RecognitionResult(lines: [], barcode: barcode),
            search: SearchSpy(.success([first, second]))
        )
        #expect(outcomes == [.pickAlbum([first, second], code: .barcode(barcode))])
    }

    @Test func noReleasesWithWordsGoToConfirmWithTheBarcodeBadge() async throws {
        let outcomes = try await run(
            RecognitionResult(lines: titleLines, barcode: barcode),
            search: SearchSpy(.success([]))
        )
        guard case .confirm(let words, let code) = outcomes.first else {
            Issue.record("Expected confirm, got \(String(describing: outcomes.first))")
            return
        }
        #expect(!words.isEmpty)
        #expect(code == barcode)
    }

    @Test func noReleasesAndNoWordsGoToCouldNotRead() async throws {
        let outcomes = try await run(
            RecognitionResult(lines: [], barcode: barcode),
            search: SearchSpy(.success([]))
        )
        #expect(outcomes == [.couldNotRead])
    }

    @Test func offlineErrorShowsTheSearchByTextMessageAndNeverFallsBackToText() async throws {
        let log = OutcomeLog()
        let model = try makeModel(
            StubReader(result: .success(RecognitionResult(lines: titleLines, barcode: barcode))),
            search: SearchSpy(.failure(.offline)),
            log: log
        )
        model.start()
        for _ in 0..<200 where model.status == nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(model.status == StatusContent.content(for: .offline))
        #expect(log.outcomes.isEmpty)
    }

    @Test func tryAgainSearchesTheBarcodeAgainWithoutRereadingThePhoto() async throws {
        let release = Self.release(id: 5, masterID: 50)
        let search = SearchSpy(.failure(.offline), .success([release]))
        let log = OutcomeLog()
        let model = try makeModel(
            StubReader(result: .success(RecognitionResult(lines: [], barcode: barcode))),
            search: search,
            log: log
        )
        model.start()
        for _ in 0..<200 where model.status == nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        model.retry()
        #expect(model.status == nil)
        for _ in 0..<200 where log.outcomes.isEmpty {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(log.outcomes == [.result(.scannedRelease(release: release, code: .barcode(barcode)))])
        #expect(search.queries.count == 2)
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
            search: SearchSpy().search,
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
        let model = try makeModel(
            StubReader(result: .success(RecognitionResult(lines: titleLines, barcode: nil))),
            log: log
        )
        model.cancel()
        model.start()
        try await Task.sleep(for: .milliseconds(100))
        #expect(log.outcomes.isEmpty)
    }

    private func failedBarcodeModel(search: SearchSpy, log: OutcomeLog) async throws -> ReadingCoverModel {
        let model = try makeModel(
            StubReader(result: .success(RecognitionResult(lines: [], barcode: barcode))),
            search: search,
            log: log
        )
        model.start()
        for _ in 0..<200 where model.status == nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        return model
    }

    @Test func signingInAfterARateLimitRepeatsTheBarcodeSearch() async throws {
        let release = Self.release(id: 5, masterID: 50)
        let search = SearchSpy(.failure(.rateLimited), .success([release]))
        let log = OutcomeLog()
        let model = try await failedBarcodeModel(search: search, log: log)

        await model.retry(afterSignIn: signInAttempt(returning: testAccount))
        for _ in 0..<200 where log.outcomes.isEmpty {
            try await Task.sleep(for: .milliseconds(10))
        }

        #expect(log.outcomes == [.result(.scannedRelease(release: release, code: .barcode(barcode)))])
        #expect(search.queries.count == 2)
    }

    @Test func cancellingSignInKeepsTheRateLimitStatus() async throws {
        let search = SearchSpy(.failure(.rateLimited))
        let model = try await failedBarcodeModel(search: search, log: OutcomeLog())

        await model.retry(afterSignIn: signInAttempt(returning: nil))

        #expect(model.status == .content(for: .rateLimited))
        #expect(search.queries.count == 1)
    }
}
