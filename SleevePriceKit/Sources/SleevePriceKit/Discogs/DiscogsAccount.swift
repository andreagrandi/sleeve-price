/// An OAuth token and its secret: a request token during sign-in, an access token after it.
public struct OAuthToken: Codable, Equatable, Sendable {
    public let token: String
    public let secret: String

    public init(token: String, secret: String) {
        self.token = token
        self.secret = secret
    }
}

/// The signed-in Discogs user and the access token that signs their requests.
public struct DiscogsAccount: Codable, Equatable, Sendable {
    public let username: String
    public let accessToken: OAuthToken

    public init(username: String, accessToken: OAuthToken) {
        self.username = username
        self.accessToken = accessToken
    }
}

