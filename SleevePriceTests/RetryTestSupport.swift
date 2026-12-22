import Foundation
import SleevePriceKit
@testable import SleevePrice

/// A clock the tests move by hand, so backoff checks need no waiting.
final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var current = Date(timeIntervalSince1970: 1_000_000)

    var date: Date {
        lock.withLock { current }
    }

    func advance(by seconds: TimeInterval) {
        lock.withLock { current = current.addingTimeInterval(seconds) }
    }
}

/// A flag a stub reads, so a test can make the next request succeed.
final class FailureSwitch: @unchecked Sendable {
    private let lock = NSLock()
    private var value = true

    var isOn: Bool {
        get { lock.withLock { value } }
        set { lock.withLock { value = newValue } }
    }
}

/// Counts how many times a stub was called.
final class CallCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    var count: Int {
        get { lock.withLock { value } }
        set { lock.withLock { value = newValue } }
    }
}

private struct EmptyAccountStorage: AccountStorage {
    func load() -> DiscogsAccount? { nil }
    func save(_ account: DiscogsAccount) {}
    func delete() {}
}

/// A real store around a stubbed Discogs sign-in. A nil account is a sign-in the user cancelled.
@MainActor
func signInAttempt(returning account: DiscogsAccount?) -> AccountStore.SignInAttempt {
    let store = AccountStore(
        account: nil,
        storage: EmptyAccountStorage(),
        client: DiscogsClient(credentials: DiscogsCredentials(key: "k", secret: "s")),
        signIn: { _ in account }
    )
    return { await store.signIn(authorize: { _ in nil }) }
}

let testAccount = DiscogsAccount(username: "example", accessToken: OAuthToken(token: "tok", secret: "sec"))
