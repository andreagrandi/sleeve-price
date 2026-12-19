import CoreGraphics
import Testing
@testable import SleevePrice

struct GuideCropTests {
    private let preview = CGSize(width: 393, height: 852)
    private let image = CGSize(width: 3024, height: 4032)
    // The 3:4 video is 393 wide and 524 tall, centred, so it starts at y = 164.
    private let scale: CGFloat = 3024.0 / 393.0
    private let centredGuide = CGRect(x: 46.5, y: 276, width: 300, height: 300)

    @Test func centredGuideMapsToPixelRectWithoutMargin() throws {
        let rect = try #require(
            GuideCrop.pixelRect(guide: centredGuide, previewSize: preview, imageSize: image, margin: 0)
        )
        let expected = CGRect(x: 46.5 * scale, y: (276 - 164) * scale, width: 300 * scale, height: 300 * scale).integral
        #expect(rect == expected)
    }

    @Test func marginGrowsTheGuideOnEverySide() throws {
        let rect = try #require(
            GuideCrop.pixelRect(guide: centredGuide, previewSize: preview, imageSize: image, margin: 0.1)
        )
        let expected = CGRect(x: 16.5 * scale, y: (246 - 164) * scale, width: 360 * scale, height: 360 * scale).integral
        #expect(rect == expected)
    }

    @Test func defaultMarginIsEightPercent() throws {
        let rect = try #require(GuideCrop.pixelRect(guide: centredGuide, previewSize: preview, imageSize: image))
        let expected = CGRect(x: 22.5 * scale, y: (252 - 164) * scale, width: 348 * scale, height: 348 * scale).integral
        #expect(rect == expected)
    }

    @Test func guideNearTheEdgesIsClampedToTheImage() throws {
        let guide = CGRect(x: 0, y: 164, width: 100, height: 100)
        let rect = try #require(GuideCrop.pixelRect(guide: guide, previewSize: preview, imageSize: image, margin: 0.5))
        #expect(rect.minX == 0)
        #expect(rect.minY == 0)
        // The guide grows to x -50...150 and y 114...314 in the preview, so only the far edges stay inside.
        #expect(rect.maxX == (150 * scale).rounded(.up))
        #expect(rect.maxY == (150 * scale).rounded(.up))
    }

    @Test func guideCoveringMoreThanTheImageIsClampedToTheImage() throws {
        let guide = CGRect(x: -50, y: 0, width: 500, height: 852)
        let rect = try #require(GuideCrop.pixelRect(guide: guide, previewSize: preview, imageSize: image))
        #expect(rect == CGRect(origin: .zero, size: image))
    }

    @Test func guideInsideTheBarsWithoutOverlapReturnsNil() {
        let guide = CGRect(x: 100, y: 0, width: 50, height: 50)
        #expect(GuideCrop.pixelRect(guide: guide, previewSize: preview, imageSize: image, margin: 0) == nil)
    }

    @Test func degenerateInputsReturnNil() {
        #expect(GuideCrop.pixelRect(guide: centredGuide, previewSize: .zero, imageSize: image) == nil)
        #expect(GuideCrop.pixelRect(guide: centredGuide, previewSize: preview, imageSize: .zero) == nil)
        #expect(GuideCrop.pixelRect(guide: .zero, previewSize: preview, imageSize: image) == nil)
        #expect(
            GuideCrop.pixelRect(guide: CGRect(x: 10, y: 300, width: 0, height: 50), previewSize: preview, imageSize: image) == nil
        )
    }
}
