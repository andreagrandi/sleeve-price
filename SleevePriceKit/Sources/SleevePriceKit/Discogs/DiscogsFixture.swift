import Foundation

/// A recorded Discogs response, shared by unit tests and the app's fixture mode.
/// File names follow the rule in scripts/record-discogs-fixtures.sh.
public struct DiscogsFixture: Sendable {
    public let status: Int
    public let headers: [String: String]
    public let body: Data

    public init(status: Int, headers: [String: String], body: Data) {
        self.status = status
        self.headers = headers
        self.body = body
    }

    /// The fixture file name for a request URL: path, then sorted query items, as slugs.
    public static func fileName(for url: URL) -> String {
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        var name = (components?.path ?? url.path)
            .drop(while: { $0 == "/" })
            .replacingOccurrences(of: "/", with: "-")
        let pairs = (components?.queryItems ?? []).map { "\($0.name)=\($0.value ?? "")" }
        for pair in pairs.sorted(by: { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }) {
            let separator = pair.firstIndex(of: "=") ?? pair.endIndex
            let value = pair[separator...].dropFirst()
            name += "_\(slug(pair[..<separator]))-\(slug(value))"
        }
        return name + ".json"
    }

    /// Loads the fixture for a URL from a folder, or returns nil when there is none.
    public static func load(for url: URL, in directory: URL) throws -> DiscogsFixture? {
        let file = directory.appendingPathComponent(fileName(for: url))
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        guard
            let root = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any],
            let status = root["status"] as? Int
        else { throw CocoaError(.fileReadCorruptFile) }

        let headers = root["headers"] as? [String: String] ?? [:]
        var body = Data()
        if let json = root["body"], !(json is NSNull) {
            body = try JSONSerialization.data(withJSONObject: json, options: [.fragmentsAllowed])
        }
        return DiscogsFixture(status: status, headers: headers, body: body)
    }

    public func response(for url: URL) -> HTTPURLResponse {
        HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!
    }

    private static func slug(_ text: some StringProtocol) -> String {
        var result = ""
        var pendingDash = false
        for scalar in text.lowercased().unicodeScalars {
            let isAlphanumeric = ("a"..."z").contains(scalar) || ("0"..."9").contains(scalar)
            if isAlphanumeric {
                if pendingDash && !result.isEmpty { result += "-" }
                pendingDash = false
                result.unicodeScalars.append(scalar)
            } else {
                pendingDash = true
            }
        }
        return result
    }
}
