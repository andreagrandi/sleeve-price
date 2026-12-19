import CoreGraphics
import CoreText
import Foundation

/// Draws cover-like images in code so the tests need no photo files.
enum SyntheticCover {
    private static let leftOdd = [
        "0001101", "0011001", "0010011", "0111101", "0100011",
        "0110001", "0101111", "0111011", "0110111", "0001011"
    ]
    private static let leftEven = [
        "0100111", "0110011", "0011011", "0100001", "0011101",
        "0111001", "0000101", "0010001", "0001001", "0010111"
    ]
    private static let right = [
        "1110010", "1100110", "1101100", "1000010", "1011100",
        "1001110", "1010000", "1000100", "1001000", "1110100"
    ]
    private static let parity = [
        "LLLLLL", "LLGLGG", "LLGGLG", "LLGGGL", "LGLLGG",
        "LGGLLG", "LGGGLL", "LGLGLG", "LGLGGL", "LGGLGL"
    ]

    /// Bit string of an EAN-13 symbol, including start, middle and end guards.
    static func ean13Modules(_ code: String) -> [Bool] {
        let digits = code.compactMap { $0.wholeNumberValue }
        precondition(digits.count == 13, "EAN-13 needs 13 digits")
        var bits = "101"
        let pattern = Array(parity[digits[0]])
        for (index, digit) in digits[1...6].enumerated() {
            bits += pattern[index] == "L" ? leftOdd[digit] : leftEven[digit]
        }
        bits += "01010"
        for digit in digits[7...12] {
            bits += right[digit]
        }
        bits += "101"
        return bits.map { $0 == "1" }
    }

    static func textImage(lines: [String], size: CGSize = CGSize(width: 1200, height: 800)) -> CGImage {
        render(size: size) { context in
            drawText(lines, in: context, size: size, topInset: 100)
        }
    }

    static func barcodeImage(code: String, moduleWidth: Int = 6) -> CGImage {
        let modules = ean13Modules(code)
        let quietZone = 12 * moduleWidth
        let barHeight = 160 * moduleWidth / 2
        let size = CGSize(
            width: modules.count * moduleWidth + 2 * quietZone,
            height: barHeight + 2 * quietZone
        )
        return render(size: size) { context in
            drawBars(modules, in: context, moduleWidth: moduleWidth, x: quietZone, y: quietZone, height: barHeight)
        }
    }

    static func textAndBarcodeImage(lines: [String], code: String, moduleWidth: Int = 6) -> CGImage {
        let modules = ean13Modules(code)
        let quietZone = 12 * moduleWidth
        let barHeight = 120 * moduleWidth / 2
        let barcodeWidth = modules.count * moduleWidth + 2 * quietZone
        let size = CGSize(width: max(1200, barcodeWidth), height: 1200)
        return render(size: size) { context in
            drawText(lines, in: context, size: size, topInset: 100)
            drawBars(
                modules,
                in: context,
                moduleWidth: moduleWidth,
                x: (Int(size.width) - modules.count * moduleWidth) / 2,
                y: quietZone,
                height: barHeight
            )
        }
    }

    private static func render(size: CGSize, draw: (CGContext) -> Void) -> CGImage {
        let context = CGContext(
            data: nil,
            width: Int(size.width),
            height: Int(size.height),
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.setFillColor(CGColor(red: 0.96, green: 0.96, blue: 0.94, alpha: 1))
        context.fill(CGRect(origin: .zero, size: size))
        draw(context)
        return context.makeImage()!
    }

    private static func drawBars(
        _ modules: [Bool], in context: CGContext, moduleWidth: Int, x: Int, y: Int, height: Int
    ) {
        context.setFillColor(CGColor(gray: 0, alpha: 1))
        for (index, isBar) in modules.enumerated() where isBar {
            context.fill(CGRect(x: x + index * moduleWidth, y: y, width: moduleWidth, height: height))
        }
    }

    private static func drawText(_ lines: [String], in context: CGContext, size: CGSize, topInset: CGFloat) {
        let font = CTFontCreateWithName("Helvetica-Bold" as CFString, 110, nil)
        let attributes: [CFString: Any] = [
            kCTFontAttributeName: font,
            kCTForegroundColorAttributeName: CGColor(gray: 0.05, alpha: 1)
        ]
        for (index, text) in lines.enumerated() {
            let line = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, text as CFString, attributes as CFDictionary))
            context.textPosition = CGPoint(x: 60, y: size.height - topInset - 110 - CGFloat(index) * 190)
            CTLineDraw(line, context)
        }
    }
}
