import Foundation

/// Check digit and normalisation rules for retail barcodes.
/// Pure and free of Vision so the rules can be tested without an image.
public enum Barcode {
    /// Returns the code in one canonical form, or nil when it is not a valid EAN or UPC.
    /// EAN-13 codes that start with 0 and UPC-E codes become 12-digit UPC-A.
    /// Vision reports the symbology, so an 8-digit code is never guessed between EAN-8 and UPC-E.
    public static func normalised(_ payload: String, isUPCE: Bool = false) -> String? {
        let trimmed = payload.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.allSatisfy({ $0.isASCII && $0.isNumber }) else {
            return nil
        }
        let digits = trimmed.compactMap { $0.wholeNumberValue }
        switch digits.count {
        case 13:
            guard hasValidCheckDigit(digits) else { return nil }
            return digits[0] == 0 ? string(Array(digits.dropFirst())) : string(digits)
        case 12:
            return hasValidCheckDigit(digits) ? string(digits) : nil
        case 8 where isUPCE:
            guard let expanded = expandUPCE(digits), hasValidCheckDigit(expanded) else {
                return nil
            }
            return string(expanded)
        case 8:
            return hasValidCheckDigit(digits) ? string(digits) : nil
        default:
            return nil
        }
    }

    /// Checks the last digit against the weighted sum of the others (weights 3, 1, 3 from the right).
    static func hasValidCheckDigit(_ digits: [Int]) -> Bool {
        guard digits.count >= 2 else { return false }
        let body = digits.dropLast().reversed()
        var sum = 0
        for (index, digit) in body.enumerated() {
            sum += digit * (index % 2 == 0 ? 3 : 1)
        }
        return (10 - sum % 10) % 10 == digits[digits.count - 1]
    }

    /// Expands an 8-digit UPC-E code to its 12-digit UPC-A form, or nil for number systems other than 0 and 1.
    static func expandUPCE(_ digits: [Int]) -> [Int]? {
        guard digits.count == 8, digits[0] == 0 || digits[0] == 1 else { return nil }
        let d = digits
        let body: [Int]
        switch d[6] {
        case 0, 1, 2:
            body = [d[1], d[2], d[6], 0, 0, 0, 0, d[3], d[4], d[5]]
        case 3:
            body = [d[1], d[2], d[3], 0, 0, 0, 0, 0, d[4], d[5]]
        case 4:
            body = [d[1], d[2], d[3], d[4], 0, 0, 0, 0, 0, d[5]]
        default:
            body = [d[1], d[2], d[3], d[4], d[5], 0, 0, 0, 0, d[6]]
        }
        return [d[0]] + body + [d[7]]
    }

    private static func string(_ digits: [Int]) -> String {
        digits.map(String.init).joined()
    }
}
