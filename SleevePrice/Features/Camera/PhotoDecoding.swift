import CoreGraphics
import Foundation
import ImageIO

enum PhotoDecodingError: Error {
    case unreadable
}

/// Decodes image data into an upright CGImage, applying EXIF orientation.
/// Shared by the shutter and the photo library so both feed recognition the same way.
func decodeImage(data: Data) throws -> CGImage {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
        throw PhotoDecodingError.unreadable
    }
    let options: [CFString: Any] = [
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceThumbnailMaxPixelSize: 4096
    ]
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
        throw PhotoDecodingError.unreadable
    }
    return image
}
