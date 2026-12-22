import CoreGraphics
import Foundation
import Observation
import SleevePriceKit

/// Where the app goes once a cover has been read.
enum ReadingOutcome: Equatable {
    case confirm(words: [String], barcode: String?)
    case couldNotRead
    case result(ResultSource)
    case pickAlbum([SearchResult], code: ScannedCode?)
}

/// Reads one captured photo in a task that Cancel can stop. A barcode is searched before any text.
@Observable
@MainActor
final class ReadingCoverModel {
    typealias Search = SearchByTextModel.Search

    let photo: CapturedPhoto
    /// Set when the barcode search failed. The screen then offers Try again and Cancel.
    private(set) var status: StatusContent?

    private let reader: any CoverReader
    private let search: Search
    private let onOutcome: @MainActor (ReadingOutcome) -> Void
    private let onCancel: @MainActor () -> Void
    private var task: Task<Void, Never>?
    private var recognition: RecognitionResult?
    private var isStopped = false

    init(
        photo: CapturedPhoto,
        reader: any CoverReader,
        search: @escaping Search,
        onOutcome: @escaping @MainActor (ReadingOutcome) -> Void,
        onCancel: @escaping @MainActor () -> Void
    ) {
        self.photo = photo
        self.reader = reader
        self.search = search
        self.onOutcome = onOutcome
        self.onCancel = onCancel
    }

    /// Starts reading once. Later calls do nothing, so a screen that appears twice reads once.
    func start() {
        guard task == nil, !isStopped else { return }
        task = Task { [weak self] in
            await self?.read()
        }
    }

    /// Repeats the failed barcode search without reading the photo again.
    func retry() {
        guard let recognition, status != nil, !isStopped else { return }
        status = nil
        task = Task { [weak self] in
            await self?.resolve(recognition)
        }
    }

    /// Signs in and repeats the failed barcode search. A cancelled sign-in changes nothing.
    func retry(afterSignIn signIn: AccountStore.SignInAttempt) async {
        guard await signIn() else { return }
        retry()
    }

    /// The Cancel button: stops reading and returns to the camera.
    func cancel() {
        stop()
        onCancel()
    }

    /// Stops reading without navigating, for when the screen goes away by other means.
    func stop() {
        isStopped = true
        task?.cancel()
    }

    /// Goes to Confirm search when words were read, and to Couldn't read when there is nothing to confirm.
    static func textOutcome(words: [String], barcode: String?) -> ReadingOutcome {
        words.isEmpty ? .couldNotRead : .confirm(words: words, barcode: barcode)
    }

    private func read() async {
        let result: RecognitionResult
        do {
            result = try await reader.read(photo.recognition)
        } catch {
            finish(with: .couldNotRead)
            return
        }
        recognition = result
        await resolve(result)
    }

    private func resolve(_ result: RecognitionResult) async {
        let words = SearchWordCleaner.words(from: result.lines)
        guard let code = result.barcode else {
            finish(with: Self.textOutcome(words: words, barcode: nil))
            return
        }
        let query = SearchQuery.barcode(code)
        do throws(DiscogsError) {
            let results = try await search(query)
            switch SearchRouting.route(results: results, for: query) {
            case .noResults: finish(with: Self.textOutcome(words: words, barcode: code))
            case .pickAlbum(let results, let code): finish(with: .pickAlbum(results, code: code))
            case .result(let source): finish(with: .result(source))
            }
        } catch {
            guard !isStopped, !Task.isCancelled else { return }
            status = .content(for: error)
        }
    }

    private func finish(with outcome: ReadingOutcome) {
        // A reader that ignores cancellation can still answer late.
        guard !isStopped, !Task.isCancelled else { return }
        isStopped = true
        onOutcome(outcome)
    }
}
