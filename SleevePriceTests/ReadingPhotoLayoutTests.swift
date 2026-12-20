import CoreGraphics
import Testing
@testable import SleevePrice

struct ReadingPhotoLayoutTests {
    private let target = CGRect(x: 46.5, y: 200, width: 300, height: 300)

    @Test func squareFocusLandsExactlyOnTheTarget() throws {
        let imageSize = CGSize(width: 1000, height: 2000)
        let focus = CGRect(x: 300, y: 700, width: 400, height: 400)
        let frame = try #require(ReadingPhotoLayout.imageFrame(imageSize: imageSize, focus: focus, target: target))
        let scale = frame.width / imageSize.width
        let mapped = CGRect(
            x: frame.minX + focus.minX * scale,
            y: frame.minY + focus.minY * scale,
            width: focus.width * scale,
            height: focus.height * scale
        )
        #expect(abs(mapped.minX - target.minX) < 0.001)
        #expect(abs(mapped.minY - target.minY) < 0.001)
        #expect(abs(mapped.width - target.width) < 0.001)
        #expect(abs(mapped.height - target.height) < 0.001)
        #expect(abs(frame.height / imageSize.height - scale) < 0.0001)
    }

    @Test func portraitFullImageFocusCoversTheTarget() throws {
        let imageSize = CGSize(width: 300, height: 400)
        let focus = CGRect(origin: .zero, size: imageSize)
        let frame = try #require(ReadingPhotoLayout.imageFrame(imageSize: imageSize, focus: focus, target: target))
        #expect(frame.width == 300)
        #expect(frame.height == 400)
        #expect(frame.contains(target))
        #expect(frame.midX == target.midX)
        #expect(frame.midY == target.midY)
    }

    @Test func degenerateInputsGiveNoFrame() {
        let size = CGSize(width: 100, height: 100)
        let focus = CGRect(x: 0, y: 0, width: 50, height: 50)
        #expect(ReadingPhotoLayout.imageFrame(imageSize: .zero, focus: focus, target: target) == nil)
        #expect(ReadingPhotoLayout.imageFrame(imageSize: size, focus: .zero, target: target) == nil)
        #expect(ReadingPhotoLayout.imageFrame(imageSize: size, focus: focus, target: .zero) == nil)
    }

    @Test func cameraGuideLandsOnTheReadingFrame() throws {
        let preview = CGSize(width: 393, height: 852)
        let image = CGSize(width: 3024, height: 4032)
        let guide = CGRect(x: 16.5, y: 250, width: 360, height: 360)
        let focus = try #require(GuideCrop.pixelRect(guide: guide, previewSize: preview, imageSize: image, margin: 0))
        let frame = try #require(ReadingPhotoLayout.imageFrame(imageSize: image, focus: focus, target: target))
        let scale = frame.width / image.width
        // The guide is 360pt on the camera and the frame 300pt, so the photo shrinks to 5/6 of its camera size.
        #expect(abs(scale - 300 / focus.width) < 0.0001)
        // The pixel rect is rounded to whole pixels, so allow half a point.
        let mapped = CGRect(
            x: frame.minX + focus.minX * scale,
            y: frame.minY + focus.minY * scale,
            width: focus.width * scale,
            height: focus.height * scale
        )
        #expect(abs(mapped.minX - target.minX) < 0.5)
        #expect(abs(mapped.minY - target.minY) < 0.5)
        #expect(abs(mapped.width - 300) < 0.5)
        #expect(abs(mapped.height - 300) < 0.5)
    }
}
