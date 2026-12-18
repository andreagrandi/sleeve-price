import Foundation
import Testing
@testable import SleevePriceKit

/// Runs a body against a client backed by the fixtures, then reports every unmatched URL as an issue.
func withFixtureClient(
    _ body: (DiscogsClient) async throws -> Void
) async rethrows {
    StubURLProtocol.installFixtures()
    let client = DiscogsClient(
        credentials: DiscogsCredentials(key: "fixtures", secret: "fixtures"),
        session: StubURLProtocol.session(),
        sleep: { _ in }
    )
    do {
        try await body(client)
    } catch {
        reportUnmatchedFixtures()
        throw error
    }
    reportUnmatchedFixtures()
}

func reportUnmatchedFixtures() {
    for url in StubURLProtocol.unmatchedFixtureURLs {
        Issue.record("No Discogs fixture for \(url.absoluteString), expected \(DiscogsFixture.fileName(for: url))")
    }
}
