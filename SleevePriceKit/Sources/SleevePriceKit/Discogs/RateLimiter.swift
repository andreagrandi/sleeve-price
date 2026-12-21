import Foundation

// Discogs rate limit, confirmed on the live API on 2026-12-18:
//
// - Authenticated requests get 60 per minute. Unauthenticated requests get 25.
// - The limit is a moving 60 second window, not a fixed minute.
// - Every response carries X-Discogs-Ratelimit (the limit), X-Discogs-Ratelimit-Used
//   and X-Discogs-Ratelimit-Remaining.
// - A 429 has no Retry-After header. Its body is sometimes
//   {"message": "You are making requests too quickly."} and sometimes empty.
//   The recorded fixture marketplace-stats-4790817_curr-abbr-eur.json is a real 429.

/// Caps concurrent requests and slows sending when the remaining allowance is low.
actor RateLimiter {
    typealias Sleep = @Sendable (Duration) async throws -> Void

    private struct Waiter {
        let id: UUID
        let continuation: CheckedContinuation<Void, any Error>
    }

    private let maxInFlight: Int
    private let lowRemaining: Int
    private let sleep: Sleep
    private var inFlight = 0
    private var waiters: [Waiter] = []
    private var limit = 60
    private var remaining: Int?

    init(maxInFlight: Int = 4, lowRemaining: Int = 5, sleep: @escaping Sleep) {
        self.maxInFlight = maxInFlight
        self.lowRemaining = lowRemaining
        self.sleep = sleep
    }

    var inFlightCount: Int { inFlight }
    var waitingCount: Int { waiters.count }

    /// Waits for a free slot, then pauses when the last response reported little headroom.
    /// Every successful call must be paired with release(). A throw means no slot is held.
    func acquire() async throws {
        try Task.checkCancellation()
        if inFlight < maxInFlight && waiters.isEmpty {
            inFlight += 1
        } else {
            try await waitForSlot()
        }

        // With under `lowRemaining` calls left, spread sends over the window: 60s / limit between them.
        guard let remaining, remaining < lowRemaining else { return }
        do {
            try await sleep(.seconds(60) / limit)
            try Task.checkCancellation()
        } catch {
            release()
            throw error
        }
    }

    /// Frees a slot, or hands it straight to the oldest waiter.
    func release() {
        if waiters.isEmpty {
            inFlight -= 1
        } else {
            waiters.removeFirst().continuation.resume()
        }
    }

    /// Stores the allowance reported by the latest response.
    func record(limit: Int?, remaining: Int?) {
        if let limit, limit > 0 { self.limit = limit }
        if let remaining { self.remaining = remaining }
    }

    /// Forgets the reported allowance, for when requests move to another credential.
    func resetAllowance() {
        limit = 60
        remaining = nil
    }

    private func waitForSlot() async throws {
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                // The cancel handler can run before this body, so check again before queueing.
                if Task.isCancelled {
                    continuation.resume(throwing: CancellationError())
                } else {
                    waiters.append(Waiter(id: id, continuation: continuation))
                }
            }
        } onCancel: {
            Task { await self.cancelWaiter(id: id) }
        }
    }

    private func cancelWaiter(id: UUID) {
        guard let index = waiters.firstIndex(where: { $0.id == id }) else { return }
        waiters.remove(at: index).continuation.resume(throwing: CancellationError())
    }
}
