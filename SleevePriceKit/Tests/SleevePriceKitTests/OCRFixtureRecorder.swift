import Foundation
import ImageIO
import Testing
@testable import SleevePriceKit

/// Records raw Vision output for a folder of cover images. Skipped unless SLEEVE_PRICE_COVERS_DIR is set.
/// The images stay outside the repo. Set SLEEVE_PRICE_OCR_OUT to a folder to write one JSON file per cover.
struct OCRFixtureRecorder {
    private static let coversDirectory = ProcessInfo.processInfo.environment["SLEEVE_PRICE_COVERS_DIR"]

    @Test(.enabled(if: coversDirectory != nil))
    func recordsRawLinesForEveryCover() async throws {
        let directory = URL(fileURLWithPath: try #require(Self.coversDirectory))
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { !$0.lastPathComponent.hasPrefix(".") }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let outputPath = ProcessInfo.processInfo.environment["SLEEVE_PRICE_OCR_OUT"]
        let reader = VisionCoverReader()

        for file in files {
            guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
                  let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
                print("OCR skip, not an image: \(file.lastPathComponent)")
                continue
            }
            let result = try await reader.read(image)
            let data = try encoder.encode(result.lines)
            let name = file.deletingPathExtension().lastPathComponent
            if let outputPath {
                try data.write(to: URL(fileURLWithPath: outputPath).appendingPathComponent("\(name).json"))
            } else {
                print("OCR \(name)\n\(String(decoding: data, as: UTF8.self))")
            }
        }
    }
}
