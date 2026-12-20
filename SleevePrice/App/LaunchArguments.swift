#if DEBUG
import Foundation

extension ProcessInfo {
    /// The value after a launch flag, as in `-resultCountry UK`. Nil when the flag or its value is missing.
    func value(afterFlag flag: String) -> String? {
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    func hasFlag(_ flag: String) -> Bool {
        arguments.contains(flag)
    }
}
#endif
