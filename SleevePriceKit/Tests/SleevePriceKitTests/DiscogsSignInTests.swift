import Foundation
import Testing
@testable import SleevePriceKit

private let credentials = DiscogsCredentials(key: "key123", secret: "secret456")
private let userToken = OAuthToken(token: "user-token", secret: "user-secret")
private let guestHeader = "Discogs key=key123, secret=secret456"

private func makeClient(userToken: OAuthToken? = nil) -> DiscogsClient {
    DiscogsClient(credentials: credentials, userToken: userToken, session: StubURLProtocol.session(), sleep: { _ in })
}

private func authorization(_ request: URLRequest) -> String {
    request.value(forHTTPHeaderField: "Authorization") ?? ""
}

private func respond(_ request: URLRequest, status: Int = 200, body: String = "{}") -> (HTTPURLResponse, Data) {
    (HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!, Data(body.utf8))
}

/// Answers the three sign-in endpoints, with the identity from the fixture.
private func installSignIn() throws {
    let directory = Bundle.module.resourceURL!.appendingPathComponent("Fixtures/Discogs")
    let identityURL = URL(string: "https://api.discogs.com/oauth/identity")!
    let identity = try #require(try DiscogsFixture.load(for: identityURL, in: directory))
    StubURLProtocol.install { request in
        switch request.url?.lastPathComponent {
        case "request_token":
            respond(request, body: "oauth_token=req&oauth_token_secret=reqsecret&oauth_callback_confirmed=true")
        case "access_token":
            respond(request, body: "oauth_token=acc&oauth_token_secret=accsecret")
        case "identity":
            (identity.response(for: request.url!), identity.body)
        default:
            respond(request, status: 404)
        }
    }
}

struct OAuthHeaderTests {
    /// The PLAINTEXT examples from OAuth Core 1.0a, section 9.4.1, before the header encodes them again.
    @Test(arguments: [
        ("jjd999tj88uiths3", "djr9rjt0jd78jf88&jjd999tj88uiths3"),
        ("jjd99$tj88uiths3", "djr9rjt0jd78jf88&jjd99%24tj88uiths3"),
        (nil, "djr9rjt0jd78jf88&")
    ])
    func signatureMatchesTheSpecExamples(tokenSecret: String?, expected: String) {
        #expect(OAuthHeader.signature(consumerSecret: "djr9rjt0jd78jf88", tokenSecret: tokenSecret) == expected)
    }

    @Test func headerCarriesTheTokenAndEncodedSignature() {
        let header = OAuthHeader.value(
            credentials: DiscogsCredentials(key: "consumer", secret: "djr9rjt0jd78jf88"),
            token: OAuthToken(token: "tok", secret: "jjd99$tj88uiths3"),
            nonce: "abc",
            timestamp: 1_700_000_000
        )
        #expect(
            header == "OAuth oauth_consumer_key=\"consumer\", oauth_nonce=\"abc\", "
                + "oauth_signature=\"djr9rjt0jd78jf88%26jjd99%2524tj88uiths3\", "
                + "oauth_signature_method=\"PLAINTEXT\", oauth_timestamp=\"1700000000\", oauth_token=\"tok\""
        )
    }
}

extension DiscogsClientTests {
    @Test func signInReturnsTheUsernameAndAccessToken() async throws {
        try installSignIn()
        var openedPage: URL?

        let account = try await DiscogsSignIn(credentials: credentials, session: StubURLProtocol.session()).run { page in
            openedPage = page
            return URL(string: "sleeveprice://oauth?oauth_token=req&oauth_verifier=ver")
        }

        #expect(openedPage?.absoluteString == "https://www.discogs.com/oauth/authorize?oauth_token=req")
        #expect(account == DiscogsAccount(username: "example", accessToken: OAuthToken(token: "acc", secret: "accsecret")))

        let requests = StubURLProtocol.seenRequests
        #expect(requests.map(\.httpMethod) == ["GET", "POST", "GET"])
        #expect(authorization(requests[0]).contains("oauth_callback=\"sleeveprice%3A%2F%2Foauth\""))
        #expect(authorization(requests[0]).contains("oauth_signature=\"secret456%26\""))
        #expect(authorization(requests[1]).contains("oauth_verifier=\"ver\""))
        #expect(authorization(requests[1]).contains("oauth_signature=\"secret456%26reqsecret\""))
        #expect(authorization(requests[2]).contains("oauth_signature=\"secret456%26accsecret\""))
    }

    @Test(arguments: [nil, "sleeveprice://oauth?denied=req"])
    func closingOrDecliningThePageReturnsNoAccount(callback: String?) async throws {
        try installSignIn()

        let account = try await DiscogsSignIn(credentials: credentials, session: StubURLProtocol.session()).run { _ in
            callback.flatMap { URL(string: $0) }
        }

        #expect(account == nil)
        #expect(StubURLProtocol.seenRequests.count == 1)
    }

    @Test func callbackForAnotherRequestTokenIsRefused() async throws {
        try installSignIn()

        await #expect(throws: DiscogsError.unreadableResponse) {
            try await DiscogsSignIn(credentials: credentials, session: StubURLProtocol.session()).run { _ in
                URL(string: "sleeveprice://oauth?oauth_token=other&oauth_verifier=ver")
            }
        }
        #expect(StubURLProtocol.seenRequests.count == 1)
    }

    @Test(arguments: [true, false])
    func everyEndpointUsesTheUserTokenOnlyWhenSignedIn(isSignedIn: Bool) async {
        StubURLProtocol.install { respond($0) }
        let client = makeClient(userToken: isSignedIn ? userToken : nil)

        // The empty bodies do not decode. Only the headers matter here.
        _ = try? await client.search(.words(["let", "it", "be"]))
        _ = try? await client.master(id: 24212)
        _ = try? await client.versions(masterID: 24212)
        _ = try? await client.stats(releaseID: 1, currency: .eur)

        let headers = StubURLProtocol.seenRequests.map(authorization)
        #expect(headers.count == 4)
        for header in headers {
            if isSignedIn {
                #expect(header.hasPrefix("OAuth "))
                #expect(header.contains("oauth_token=\"user-token\""))
                #expect(header.contains("oauth_signature=\"secret456%26user-secret\""))
            } else {
                #expect(header == guestHeader)
            }
        }
    }

    @Test func signingInAndOutChangesTheNextRequest() async throws {
        StubURLProtocol.install { respond($0) }
        let client = makeClient()

        _ = try await client.data(for: "/releases/1")
        await client.setUserToken(userToken)
        _ = try await client.data(for: "/releases/2")
        await client.setUserToken(nil)
        _ = try await client.data(for: "/releases/3")

        let headers = StubURLProtocol.seenRequests.map(authorization)
        #expect(headers[0] == guestHeader)
        #expect(headers[1].contains("oauth_token=\"user-token\""))
        #expect(headers[2] == guestHeader)
    }

    @Test func rejectedTokenFallsBackToGuestAndIsReported() async throws {
        StubURLProtocol.install { request in
            respond(request, status: authorization(request).hasPrefix("OAuth ") ? 401 : 200)
        }
        let client = makeClient(userToken: userToken)

        _ = try await client.data(for: "/releases/1")
        _ = try await client.data(for: "/releases/2")

        // The first request is sent twice. The second goes straight out as a guest.
        #expect(StubURLProtocol.seenRequests.map { authorization($0) == guestHeader } == [false, true, true])
        var rejected = client.rejectedTokens.makeAsyncIterator()
        #expect(await rejected.next() == userToken)
    }

    @Test func tokenIsKeptWhenTheGuestRequestFailsToo() async {
        StubURLProtocol.install { respond($0, status: 401) }
        let client = makeClient(userToken: userToken)

        await #expect(throws: DiscogsError.server(status: 401)) { try await client.data(for: "/releases/1") }
        await #expect(throws: DiscogsError.server(status: 401)) { try await client.data(for: "/releases/2") }

        #expect(StubURLProtocol.seenRequests.map { authorization($0) == guestHeader } == [false, true, false, true])
    }
}

