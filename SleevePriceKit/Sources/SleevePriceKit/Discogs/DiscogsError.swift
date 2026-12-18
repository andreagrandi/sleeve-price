/// Failures the Discogs client reports, so screens never see raw URL or HTTP errors.
public enum DiscogsError: Error, Equatable, Sendable {
    case offline
    case rateLimited
    case notFound
    case server(status: Int)
    case unreadableResponse
    case missingCredentials
    case cancelled
}
