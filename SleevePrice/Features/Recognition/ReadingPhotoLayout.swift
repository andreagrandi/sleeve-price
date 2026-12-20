import CoreGraphics

/// Places the whole shot on the reading screen so the sleeve sits where the scan frame is.
enum ReadingPhotoLayout {
    /// The on-screen rect of the whole image, with `focus` scaled to cover `target` and centred on it.
    static func imageFrame(imageSize: CGSize, focus: CGRect, target: CGRect) -> CGRect? {
        guard imageSize.width > 0, imageSize.height > 0,
              focus.width > 0, focus.height > 0,
              target.width > 0, target.height > 0 else { return nil }
        let scale = max(target.width / focus.width, target.height / focus.height)
        return CGRect(
            x: target.midX - focus.midX * scale,
            y: target.midY - focus.midY * scale,
            width: imageSize.width * scale,
            height: imageSize.height * scale
        )
    }
}
