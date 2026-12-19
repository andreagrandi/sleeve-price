import CoreGraphics
import Foundation
import Observation
import SleevePriceKit

/// Where the app goes once a cover has been read.
enum ReadingOutcome: Equatable {
    case confirm(words: [String], barcode: String?)
    case couldNotRead
}

/// Reads one captured photo in a task that Cancel can stop.
@Observable
@MainActor
final class ReadingCoverModel {
    let photo: CapturedPhoto

    private let reader: any CoverReader
    private let onOutcome: @MainActor (ReadingOutcome) -> Void
    private let onCancel: @MainActor () -> Void
    private var task: Task<Void, Never>?
    private var isStopped = false

    init(
        photo: CapturedPhoto,
        reader: any CoverReader,
        onOutcome: @escaping @MainActor (ReadingOutcome) -> Void,
        onCancel: @escaping @MainActor () -> Void
    ) {
        self.photo = photo
        self.reader = reader
        self.onOutcome = onOutcome
        self.onCancel = onCancel
    }

    /// Starts reading once. Later calls do nothing, so a screen that appears twice reads once.
    func start() {
        guard task == nil, !isStopped else { return }
        let image = photo.image
        let reader = reader
        task = Task { [weak self] in
            let outcome: ReadingOutcome
            do {
                outcome = Self.outcome(for: try await reader.read(image))
            } catch {
                outcome = .couldNotRead
            }
            self?.finish(with: outcome)
        }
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

    /// No words but a barcode still goes to confirm until the barcode route exists in issue #39.
    static func outcome(for result: RecognitionResult) -> ReadingOutcome {
        let words = SearchWordCleaner.words(from: result.lines)
        if words.isEmpty && result.barcode == nil {
            return .couldNotRead
        }
        return .confirm(words: words, barcode: result.barcode)
    }

    private func finish(with outcome: ReadingOutcome) {
        // A reader that ignores cancellation can still answer late.
        guard !isStopped, !Task.isCancelled else { return }
        isStopped = true
        onOutcome(outcome)
    }
}
