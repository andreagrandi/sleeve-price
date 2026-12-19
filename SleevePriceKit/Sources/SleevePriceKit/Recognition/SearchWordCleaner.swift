import Foundation

/// Turns raw OCR lines into the search words shown as chips.
/// Every rule, word list and threshold lives in this file so it can be tuned against the OCR fixtures.
public enum SearchWordCleaner {
    /// Most chips shown.
    static let maximumWords = 6

    /// Lines that are only one of these are format or label text. Matched whole line, any case.
    static let noiseWords: [String] = [
        "STEREO", "MONO", "LP", "EP", "33", "45", "RPM", "SIDE A", "SIDE B", "VINYL", "RECORDS",
        "ALBUM", "REMASTERED", "DIGITAL", "HIFI", "QUADRAPHONIC", "ALL RIGHTS RESERVED",
        // A line that is only a joining word, as in "Simon" / "and" / "Garfunkel" printed on three lines.
        "AND"
    ]

    /// Lines containing one of these as a whole word are sleeve marketing, such as "25th ANNIVERSARY LEGACY EDITION".
    static let noiseAnywhere: [String] = ["ANNIVERSARY", "EDITION", "REMASTERED", "DELUXE"]

    /// Characters trimmed from both ends of a line, such as a label logo read as "@ PARLOPHONE".
    static let strayCharacters = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "@©®™•*#|~_"))

    /// Small print is dropped only when at least `titleLineCount` lines are at least `titleHeight` tall.
    /// Credits and track lists sit below `smallPrintHeight`, while a short artist line on a sparse cover
    /// can be as low as 0.028. Heights are shares of the image height.
    static let titleHeight = 0.04
    static let titleLineCount = 2
    static let smallPrintHeight = 0.03

    /// Returns at most six words, tallest text first.
    public static func words(from lines: [RecognizedLine]) -> [String] {
        let kept = lines
            .map { (text: clean($0.text), height: $0.height) }
            .filter { isWorthKeeping($0.text) }
        let titleLines = kept.filter { $0.height >= titleHeight }.count
        let withoutSmallPrint = titleLines >= titleLineCount
            ? kept.filter { $0.height >= smallPrintHeight }
            : kept

        var seen = Set<String>()
        let unique = withoutSmallPrint.filter { seen.insert($0.text.lowercased()).inserted }

        // The index breaks ties so lines of equal height keep their reading order.
        return unique.enumerated()
            .sorted { lhs, rhs in
                lhs.element.height != rhs.element.height
                    ? lhs.element.height > rhs.element.height
                    : lhs.offset < rhs.offset
            }
            .prefix(maximumWords)
            .map { $0.element.text }
    }

    /// Whether a trimmed line should become a chip.
    static func isWorthKeeping(_ text: String) -> Bool {
        guard text.count > 1 else { return false }
        let upper = text.uppercased()
        if noiseWords.contains(upper) { return false }
        let words = upper.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        if words.contains(where: { noiseAnywhere.contains($0) }) { return false }
        return !isCatalogueNumber(text)
    }

    /// Detects "PCS 7096", "1C 062-04 433" and "AR 34001". Case sensitive, so any lowercase letter rules it out.
    /// A single all-digit word of four digits or fewer is kept because it can be a title such as "1999".
    /// "U2", "UB40" and "MC5" are kept because a catalogue number needs a separator and three digits.
    static func isCatalogueNumber(_ text: String) -> Bool {
        if text.allSatisfy(\.isASCII) && text.allSatisfy(\.isNumber) {
            return text.count > 4
        }
        return text.wholeMatch(of: separated) != nil || text.wholeMatch(of: joined) != nil
    }

    private static var separated: Regex<Substring> { #/[A-Z0-9]{1,5}[ -](?=[0-9 -]*[0-9][0-9 -]*[0-9][0-9 -]*[0-9])[0-9][0-9 -]*/# }
    private static var joined: Regex<Substring> { #/[A-Z]{1,5}[0-9]{4,}/# }

    private static func clean(_ text: String) -> String {
        text.trimmingCharacters(in: strayCharacters)
    }
}
