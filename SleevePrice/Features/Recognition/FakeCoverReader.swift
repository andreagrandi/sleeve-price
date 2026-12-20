#if DEBUG
import CoreGraphics
import Foundation
import SleevePriceKit

/// A scripted reader for UI tests, picked with `-FakeRecognizer words|nothing|slow|barcode|screenshots`.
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

    let fixture: Fixture

    /// The fake named by the launch argument, or nil when the flag is absent or unknown.
    static var fromLaunchArguments: FakeCoverReader? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: "-FakeRecognizer"),
              arguments.indices.contains(flag + 1),
              let fixture = Fixture(rawValue: arguments[flag + 1]) else { return nil }
        return FakeCoverReader(fixture: fixture)
    }

    /// The cover text of the fictional main album, as the cleaner turns it into chips.
    static let screenshotLines = [
        RecognizedLine(text: "THE VELVET HOURS", confidence: 0.9, height: 0.08),
        RecognizedLine(text: "LOW TIDE RADIO", confidence: 0.9, height: 0.06)
    ]

    func read(_ image: CGImage) async throws -> RecognitionResult {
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
