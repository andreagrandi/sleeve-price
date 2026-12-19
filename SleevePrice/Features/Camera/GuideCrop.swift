import AVFoundation
import CoreGraphics

/// Maps the on-screen frame guide to a pixel rect in the captured photo.
/// The photo must match what the user framed, so recognition does not read neighbouring sleeves.
enum GuideCrop {
    static func pixelRect(
        guide: CGRect,
        previewSize: CGSize,
        imageSize: CGSize,
        margin: CGFloat = 0.08
    ) -> CGRect? {
        guard previewSize.width > 0, previewSize.height > 0,
              imageSize.width > 0, imageSize.height > 0,
              guide.width > 0, guide.height > 0 else { return nil }
        // The preview shows the whole frame, centred with bars, so the guide maps onto the displayed video rect.
        let video = AVMakeRect(aspectRatio: imageSize, insideRect: CGRect(origin: .zero, size: previewSize))
        guard video.width > 0, video.height > 0 else { return nil }
        let grown = guide.insetBy(dx: -guide.width * margin, dy: -guide.height * margin)
        let scale = imageSize.width / video.width
        let pixels = CGRect(
            x: (grown.minX - video.minX) * scale,
            y: (grown.minY - video.minY) * scale,
            width: grown.width * scale,
            height: grown.height * scale
        )
        let clamped = pixels.integral.intersection(CGRect(origin: .zero, size: imageSize))
        guard !clamped.isNull, clamped.width > 0, clamped.height > 0 else { return nil }
        return clamped
    }
}
