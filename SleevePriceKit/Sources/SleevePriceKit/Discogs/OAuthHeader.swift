import Foundation

/// Builds OAuth 1.0a Authorization headers with the PLAINTEXT signature, which Discogs suggests over HTTPS.
enum OAuthHeader {
    static func value(
        credentials: DiscogsCredentials,
        token: OAuthToken? = nil,
        extra: [(String, String)] = [],
        nonce: String = UUID().uuidString,
        timestamp: Int = Int(Date().timeIntervalSince1970)
    ) -> String {
        var parameters = [
            ("oauth_consumer_key", credentials.key),
            ("oauth_nonce", nonce),
            ("oauth_signature", signature(consumerSecret: credentials.secret, tokenSecret: token?.secret)),
            ("oauth_signature_method", "PLAINTEXT"),
            ("oauth_timestamp", String(timestamp))
        ]
        if let token { parameters.append(("oauth_token", token.token)) }
        parameters += extra
        return "OAuth " + parameters.map { "\($0.0)=\"\(encode($0.1))\"" }.joined(separator: ", ")
    }

    /// The two secrets, each percent-encoded, joined by "&". The "&" stays when there is no token yet.
    static func signature(consumerSecret: String, tokenSecret: String?) -> String {
        encode(consumerSecret) + "&" + encode(tokenSecret ?? "")
    }

    /// Percent-encodes everything outside the RFC 3986 unreserved characters, as OAuth requires.
    static func encode(_ value: String) -> String {
        let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return value.addingPercentEncoding(withAllowedCharacters: unreserved) ?? ""
    }
}

