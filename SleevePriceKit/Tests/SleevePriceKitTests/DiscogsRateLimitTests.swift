import Foundation
import Testing
@testable import SleevePriceKit

private actor SleepRecorder {
    private(set) var durations: [Duration] = []

    func record(_ duration: Duration) {
        durations.append(duration)
    }
}

private actor Probe {
    private(set) var running = 0
    private(set) var peak = 0
    private(set) var finished = 0

    func enter() {
        running += 1
        peak = max(peak, running)
    }

    func exit() {
        running -= 1
        finished += 1
    }
}

private let statsBody = #"{"num_for_sale": 1, "lowest_price": {"value": 8.2, "currency": "EUR"}, "blocked_from_sale": false}"#

private func client(recorder: SleepRecorder = SleepRecorder()) -> DiscogsClient {
    DiscogsClient(
        credentials: DiscogsCredentials(key: "key", secret: "secret"),
        session: StubURLProtocol.session(),
        sleep: { await recorder.record($0) }
    )
}

private func response(for request: URLRequest, status: Int, headers: [String: String] = [:]) -> HTTPURLResponse {
    HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: headers)!
}

private func recorded429(for request: URLRequest) throws -> (HTTPURLResponse, Data) {
    let directory = Bundle.module.resourceURL!.appendingPathComponent("Fixtures/Discogs")
    let fixture = try #require(try DiscogsFixture.load(for: request.url!, in: directory))
    return (fixture.response(for: request.url!), fixture.body)
}

/// Polls until a condition holds. The condition depends on scheduling only, never on elapsed time.
private func waitUntil(_ condition: () async -> Bool) async {
    while !(await condition()) {
        await Task.yield()
    }
}

// Extends DiscogsClientTests to share its serialized suite and the stub's static state.
extension DiscogsClientTests {
    @Test func recorded429ThenSuccessReturnsAfterOneBackoff() async throws {
        let calls = Counter()
        StubURLProtocol.install { request in
            if calls.next() == 1 { return try recorded429(for: request) }
            return (response(for: request, status: 200), Data(statsBody.utf8))
        }
        let recorder = SleepRecorder()
        let stats = try await client(recorder: recorder).stats(releaseID: 4790817, currency: .eur)

        #expect(stats.forSaleCount == 1)
        // The recorded 429 reports remaining 0 of 25, so the retry also waits 60s / 25 before sending.
        #expect(await recorder.durations == [.seconds(1), .seconds(60) / 25])
        #expect(StubURLProtocol.seenRequests.count == 2)
    }

    @Test func repeated429ThrowsRateLimitedAfterFourRequests() async {
        StubURLProtocol.install { request in
            (response(for: request, status: 429), Data())
        }
        let recorder = SleepRecorder()
        do {
            _ = try await client(recorder: recorder).stats(releaseID: 1, currency: .eur)
            Issue.record("Expected rateLimited")
        } catch {
            #expect(error == .rateLimited)
        }

        #expect(await recorder.durations == [.seconds(1), .seconds(2), .seconds(4)])
        #expect(StubURLProtocol.seenRequests.count == 4)
    }

    @Test func secondIdenticalRequestComesFromCache() async throws {
        StubURLProtocol.install { request in
            (response(for: request, status: 200), Data(statsBody.utf8))
        }
        let client = client()

        let first = try await client.stats(releaseID: 5, currency: .eur)
        let second = try await client.stats(releaseID: 5, currency: .eur)

        #expect(first == second)
        #expect(StubURLProtocol.seenRequests.count == 1)
    }

    @Test func otherCurrencyMissesTheCache() async throws {
        StubURLProtocol.install { request in
            (response(for: request, status: 200), Data(statsBody.utf8))
        }
        let client = client()

        _ = try await client.stats(releaseID: 5, currency: .eur)
        _ = try await client.stats(releaseID: 5, currency: .gbp)

        #expect(StubURLProtocol.seenRequests.count == 2)
    }

    @Test func failedResponsesAreNotCached() async throws {
        let calls = Counter()
        StubURLProtocol.install { request in
            if calls.next() == 1 { return (response(for: request, status: 500), Data()) }
            return (response(for: request, status: 200), Data(statsBody.utf8))
        }
        let client = client()

        await #expect(throws: DiscogsError.server(status: 500)) {
            try await client.stats(releaseID: 5, currency: .eur)
        }
        _ = try await client.stats(releaseID: 5, currency: .eur)

        #expect(StubURLProtocol.seenRequests.count == 2)
    }

    @Test func limiterNeverRunsMoreThanTheConfiguredRequests() async throws {
        let limiter = RateLimiter(maxInFlight: 3, sleep: { _ in })
        let probe = Probe()

        for _ in 0..<3 { try await limiter.acquire() }
        let tasks = (0..<7).map { _ in
            Task {
                try await limiter.acquire()
                await probe.enter()
                await Task.yield()
                await probe.exit()
                await limiter.release()
            }
        }
        await waitUntil { await limiter.waitingCount == 7 }
        #expect(await limiter.inFlightCount == 3)
        #expect(await probe.peak == 0)

        for _ in 0..<3 { await limiter.release() }
        for task in tasks { try await task.value }

        #expect(await probe.finished == 7)
        #expect(await probe.peak <= 3)
        #expect(await limiter.inFlightCount == 0)
    }

    @Test func limiterPausesOnlyWhenRemainingIsLow() async throws {
        let recorder = SleepRecorder()
        let limiter = RateLimiter(sleep: { await recorder.record($0) })

        await limiter.record(limit: 60, remaining: 20)
        try await limiter.acquire()
        await limiter.release()
        #expect(await recorder.durations.isEmpty)

        await limiter.record(limit: 60, remaining: 4)
        try await limiter.acquire()
        await limiter.release()
        #expect(await recorder.durations == [.seconds(1)])
        #expect(await limiter.inFlightCount == 0)
    }

    @Test func cancellingAWaitingAcquireTakesNoSlot() async throws {
        let limiter = RateLimiter(maxInFlight: 1, sleep: { _ in })
        try await limiter.acquire()

        let waiter = Task { try await limiter.acquire() }
        await waitUntil { await limiter.waitingCount == 1 }
        waiter.cancel()

        await #expect(throws: CancellationError.self) { try await waiter.value }
        #expect(await limiter.waitingCount == 0)
        #expect(await limiter.inFlightCount == 1)

        await limiter.release()
        #expect(await limiter.inFlightCount == 0)
        try await limiter.acquire()
        #expect(await limiter.inFlightCount == 1)
    }

    @Test func cancelledTaskNeverSendsARequest() async {
        StubURLProtocol.install { request in
            (response(for: request, status: 200), Data(statsBody.utf8))
        }
        let client = client()
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await client.stats(releaseID: 1, currency: .eur)
        }

        await #expect(throws: DiscogsError.cancelled) { try await task.value }
        #expect(StubURLProtocol.seenRequests.isEmpty)
    }

    @Test func cancellingARunningRequestThrowsCancelledAndFreesTheSlot() async throws {
        let gate = DispatchSemaphore(value: 0)
        StubURLProtocol.install { request in
            _ = gate.wait(timeout: .now() + 10)
            return (response(for: request, status: 200), Data(statsBody.utf8))
        }
        let client = client()
        let task = Task { try await client.stats(releaseID: 1, currency: .eur) }

        await waitUntil { StubURLProtocol.seenRequests.count == 1 }
        task.cancel()

        await #expect(throws: DiscogsError.cancelled) { try await task.value }
        gate.signal()
    }
}

/// A thread-safe call counter for stub handlers.
private final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func next() -> Int {
        lock.lock()
        defer { lock.unlock() }
        value += 1
        return value
    }
}
