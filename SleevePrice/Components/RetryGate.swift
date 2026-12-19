import Foundation

/// Keeps "Try again" closed until the backoff of the last failure has passed.
struct RetryGate {
    private let now: () -> Date
    private var availableAt: Date?

    init(now: @escaping () -> Date = Date.init) {
        self.now = now
    }

    var isOpen: Bool {
        guard let availableAt else { return true }
        return now() >= availableAt
    }

    /// Starts the content's backoff. Content without a delay leaves the gate open.
    mutating func block(for content: StatusContent) {
        availableAt = content.retryDelay.map { delay in
            now().addingTimeInterval(TimeInterval(delay.components.seconds))
        }
    }

    mutating func reset() {
        availableAt = nil
    }
}
