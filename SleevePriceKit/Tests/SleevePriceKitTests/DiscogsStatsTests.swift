import Foundation
import Testing
@testable import SleevePriceKit

private func statsClient(body: String) -> DiscogsClient {
    StubURLProtocol.install { request in
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        return (response, Data(body.utf8))
    }
    return DiscogsClient(
        credentials: DiscogsCredentials(key: "key", secret: "secret"),
        session: StubURLProtocol.session()
    )
}

// Extends DiscogsClientTests to share its serialized suite and the stub's static state.
extension DiscogsClientTests {
    @Test func statsRequestSendsCurrencyCode() async throws {
        let client = statsClient(body: #"{"num_for_sale": 0, "lowest_price": null, "blocked_from_sale": false}"#)
        _ = try await client.stats(releaseID: 377554, currency: .gbp)

        let url = try #require(StubURLProtocol.seenRequests.last?.url)
        #expect(url.path == "/marketplace/stats/377554")
        #expect(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
            == [URLQueryItem(name: "curr_abbr", value: "GBP")])
    }

    @Test func recordedStatsDecodeExactPriceAndCount() async throws {
        try await withFixtureClient { client in
            let stats = try await client.stats(releaseID: 377554, currency: .eur)

            #expect(stats.lowestPrice == Price(amount: try #require(Decimal(string: "8.2")), currencyCode: "EUR"))
            #expect(stats.forSaleCount == 217)
            #expect(stats.blockedFromSale == false)

            let other = try await client.stats(releaseID: 4126379, currency: .eur)
            #expect(other.lowestPrice?.amount == 40)
        }
    }

    @Test func decimalAmountIsNotRoundedThroughDouble() async throws {
        let body = #"{"num_for_sale": 1, "lowest_price": {"value": 118.63, "currency": "USD"}, "blocked_from_sale": false}"#
        let stats = try await statsClient(body: body).stats(releaseID: 1, currency: .usd)

        #expect(stats.lowestPrice?.amount == Decimal(string: "118.63"))
        #expect(stats.lowestPrice?.amount.description == "118.63")
    }

    @Test func nothingForSaleDecodesWithNoPriceAndZeroCount() async throws {
        try await withFixtureClient { client in
            let stats = try await client.stats(releaseID: 7973434, currency: .eur)

            #expect(stats.lowestPrice == nil)
            #expect(stats.forSaleCount == 0)
            #expect(stats.blockedFromSale == false)
        }
    }

    @Test func blockedReleaseDecodesWithFlagAndNullCountAsZero() async throws {
        try await withFixtureClient { client in
            let stats = try await client.stats(releaseID: 6485686, currency: .eur)

            #expect(stats.blockedFromSale == true)
            #expect(stats.lowestPrice == nil)
            #expect(stats.forSaleCount == 0)
        }
    }

    @Test func currencyListMatchesDiscogsCodes() {
        #expect(Currency.allCases.map(\.rawValue)
            == ["USD", "GBP", "EUR", "CAD", "AUD", "JPY", "CHF", "MXN", "BRL", "NZD", "SEK", "ZAR"])
    }
}
