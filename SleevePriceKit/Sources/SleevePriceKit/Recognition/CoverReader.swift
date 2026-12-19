import CoreGraphics
import Foundation
import Vision

/// One line of text found on a cover.
public struct RecognizedLine: Sendable, Equatable, Codable {
    public let text: String
    public let confidence: Float
    /// Height of the line as a share of the image height, from 0 to 1.
    public let height: Double

    public init(text: String, confidence: Float, height: Double) {
        self.text = text
        self.confidence = confidence
        self.height = height
    }
}

/// Everything read from one cover photo.
public struct RecognitionResult: Sendable, Equatable {
    /// Text lines from top to bottom.
    public let lines: [RecognizedLine]
    /// Normalised barcode with a valid check digit, if one was found.
    public let barcode: String?

    public init(lines: [RecognizedLine], barcode: String?) {
        self.lines = lines
        self.barcode = barcode
    }
}

/// Reads text and barcodes from a cover image. Kept as a protocol so callers can use a stub.
public protocol CoverReader: Sendable {
    func read(_ image: CGImage) async throws -> RecognitionResult
}

/// Reads covers with Apple's Vision framework. Everything runs on the device.
public struct VisionCoverReader: CoverReader {
    public init() {}

    public func read(_ image: CGImage) async throws -> RecognitionResult {
        try await Task.detached(priority: .userInitiated) {
            try Self.perform(on: image)
        }.value
    }

    private static func perform(on image: CGImage) throws -> RecognitionResult {
        let textRequest = VNRecognizeTextRequest()
        textRequest.recognitionLevel = .accurate
        textRequest.usesLanguageCorrection = true

        let barcodeRequest = VNDetectBarcodesRequest()
        barcodeRequest.symbologies = [.ean13, .ean8, .upce]

        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        try handler.perform([textRequest, barcodeRequest])

        // Vision's origin is bottom-left, so a larger maxY means higher on the image.
        let found = (textRequest.results ?? []).compactMap { observation -> (line: RecognizedLine, top: Double)? in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            let box = observation.boundingBox
            let line = RecognizedLine(
                text: candidate.string,
                confidence: candidate.confidence,
                height: Double(box.height)
            )
            return (line, Double(box.maxY))
        }
        let lines = found.sorted { $0.top > $1.top }.map { $0.line }

        let barcode = (barcodeRequest.results ?? [])
            .lazy
            .compactMap { observation in
                observation.payloadStringValue.flatMap {
                    Barcode.normalised($0, isUPCE: observation.symbology == .upce)
                }
            }
            .first

        return RecognitionResult(lines: lines, barcode: barcode)
    }
}
