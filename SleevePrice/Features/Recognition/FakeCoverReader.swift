#if DEBUG
import CoreGraphics
import Foundation
import SleevePriceKit

/// A scripted reader for UI tests, picked with `-FakeRecognizer words|nothing|slow|barcode|screenshots`.
/// The flag also takes a comma-separated list, as in `-FakeRecognizer slow,nothing,barcode`.
/// Each read uses the next entry, and the last entry repeats once the list runs out.
struct FakeCoverReader: CoverReader {
    enum Fixture: String {
        case words
        case nothing
        case slow
        /// A barcode that the Discogs fixtures answer with one release.
        case barcode
        /// The fictional record that the App Store screenshots show.
        case screenshots
    }

    /// Counts the reads, so the position survives however many readers the app creates.
    final class Cursor: @unchecked Sendable {
        private let lock = NSLock()
        private var reads = 0

        /// The index for this read, counting from zero.
        func next() -> Int {
            lock.lock()
            defer { lock.unlock() }
            defer { reads += 1 }
            return reads
        }
    }

    private static let launchCursor = Cursor()

    let fixtures: [Fixture]
    let cursor: Cursor

    init(fixtures: [Fixture], cursor: Cursor = Cursor()) {
        self.fixtures = fixtures
        self.cursor = cursor
    }

    /// The fake named by the launch argument, or nil when the flag is absent or any name is unknown.
    static var fromLaunchArguments: FakeCoverReader? {
        guard let fixtures = fixtures(from: ProcessInfo.processInfo.arguments) else { return nil }
        return FakeCoverReader(fixtures: fixtures, cursor: launchCursor)
    }

    /// The fixtures after `-FakeRecognizer`, in order. Nil when the flag or its value is missing, or a name is unknown.
    static func fixtures(from arguments: [String]) -> [Fixture]? {
        guard let flag = arguments.firstIndex(of: "-FakeRecognizer"), arguments.indices.contains(flag + 1) else { return nil }
        let names = arguments[flag + 1].split(separator: ",", omittingEmptySubsequences: false)
        let fixtures = names.compactMap { Fixture(rawValue: String($0)) }
        return fixtures.count == names.count && !fixtures.isEmpty ? fixtures : nil
    }

    /// The cover text of the fictional main album, as the cleaner turns it into chips.
    static let screenshotLines = [
        RecognizedLine(text: "THE VELVET HOURS", confidence: 0.9, height: 0.08),
        RecognizedLine(text: "LOW TIDE RADIO", confidence: 0.9, height: 0.06)
    ]

    func read(_ image: CGImage) async throws -> RecognitionResult {
        let fixture = fixtures[min(cursor.next(), fixtures.count - 1)]
        switch fixture {
        case .words:
            try await Task.sleep(for: .milliseconds(500))
            return RecognitionResult(
                lines: [
                    RecognizedLine(text: "THE BEATLES", confidence: 0.9, height: 0.08),
                    RecognizedLine(text: "LET IT BE", confidence: 0.9, height: 0.06)
                ],
                barcode: nil
            )
        case .screenshots:
            try await Task.sleep(for: .milliseconds(500))
            return RecognitionResult(lines: Self.screenshotLines, barcode: nil)
        case .nothing:
            try await Task.sleep(for: .milliseconds(500))
            return RecognitionResult(lines: [], barcode: nil)
        case .barcode:
            try await Task.sleep(for: .milliseconds(500))
            return RecognitionResult(lines: [], barcode: "602438310364")
        case .slow:
            // Sleeps until the task is cancelled, which throws.
            try await Task.sleep(for: .seconds(3600))
            return RecognitionResult(lines: [], barcode: nil)
        }
    }
}
#endif
