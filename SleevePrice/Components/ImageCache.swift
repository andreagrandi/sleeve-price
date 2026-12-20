import CryptoKit
import UIKit

/// Loads cover images and keeps them in memory and on disk.
/// Entries older than `maxAge` are dropped, because the Discogs terms limit how long content may be shown.
actor ImageCache {
    enum LoadError: Error {
        case badStatus
        case undecodable
    }

    /// Wraps an image with its download date so memory hits can expire too.
    private final class Entry {
        let image: UIImage
        let storedAt: Date

        init(image: UIImage, storedAt: Date) {
            self.image = image
            self.storedAt = storedAt
        }
    }

    static let shared: ImageCache = {
        let configuration = URLSessionConfiguration.default
        // The disk files are the only cache, so bytes are not stored twice.
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        var session = URLSession(configuration: configuration)
        #if DEBUG
        // Fixture mode serves the bundled covers of the fictional records. Other URLs load as usual.
        if ProcessInfo.processInfo.arguments.contains("-UseDiscogsFixtures") {
            configuration.protocolClasses = [FixtureCoverURLProtocol.self] + (configuration.protocolClasses ?? [])
            session = URLSession(configuration: configuration)
        }
        #endif
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return ImageCache(
            session: session,
            directory: caches.appendingPathComponent("Covers")
        )
    }()

    private let session: URLSession
    private let directory: URL
    private let now: @Sendable () -> Date
    private let maxAge: TimeInterval
    // NSCache is thread-safe, so the view can read it without awaiting the actor.
    private nonisolated(unsafe) let memory = NSCache<NSURL, Entry>()
    private var inFlight: [URL: Task<UIImage, Error>] = [:]

    init(
        session: URLSession,
        directory: URL,
        now: @escaping @Sendable () -> Date = Date.init,
        maxAge: TimeInterval = 6 * 60 * 60
    ) {
        self.session = session
        self.directory = directory
        self.now = now
        self.maxAge = maxAge
        memory.totalCostLimit = 50 * 1024 * 1024
    }

    /// Returns a fresh image from memory only, so a view can show it without a placeholder.
    nonisolated func cachedImage(for url: URL) -> UIImage? {
        guard let entry = memory.object(forKey: url as NSURL) else { return nil }
        guard now().timeIntervalSince(entry.storedAt) <= maxAge else {
            memory.removeObject(forKey: url as NSURL)
            return nil
        }
        return entry.image
    }

    func image(for url: URL) async throws -> UIImage {
        if let image = cachedImage(for: url) { return image }
        if let task = inFlight[url] { return try await task.value }
        let task = Task { try await self.loadFromDiskOrNetwork(url: url) }
        inFlight[url] = task
        defer { inFlight[url] = nil }
        return try await task.value
    }

    private func loadFromDiskOrNetwork(url: URL) async throws -> UIImage {
        let file = fileURL(for: url)
        if let modified = modificationDate(of: file) {
            if now().timeIntervalSince(modified) <= maxAge,
               let data = try? Data(contentsOf: file),
               let image = UIImage(data: data) {
                store(image, cost: data.count, url: url, date: modified)
                return image
            }
            try? FileManager.default.removeItem(at: file)
        }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw LoadError.badStatus
        }
        guard let image = UIImage(data: data) else { throw LoadError.undecodable }
        let date = now()
        write(data, to: file, date: date)
        store(image, cost: data.count, url: url, date: date)
        return image
    }

    private func store(_ image: UIImage, cost: Int, url: URL, date: Date) {
        memory.setObject(Entry(image: image, storedAt: date), forKey: url as NSURL, cost: cost)
    }

    private func write(_ data: Data, to file: URL, date: Date) {
        let manager = FileManager.default
        try? manager.createDirectory(at: directory, withIntermediateDirectories: true)
        guard (try? data.write(to: file, options: .atomic)) != nil else { return }
        // Stamp with the injected clock so expiry compares like with like.
        try? manager.setAttributes([.modificationDate: date], ofItemAtPath: file.path)
    }

    private func modificationDate(of file: URL) -> Date? {
        let attributes = try? FileManager.default.attributesOfItem(atPath: file.path)
        return attributes?[.modificationDate] as? Date
    }

    private func fileURL(for url: URL) -> URL {
        let digest = SHA256.hash(data: Data(url.absoluteString.utf8))
        let name = digest.map { String(format: "%02x", $0) }.joined()
        return directory.appendingPathComponent(name)
    }
}
