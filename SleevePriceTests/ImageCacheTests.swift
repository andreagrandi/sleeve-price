import Foundation
import Testing
import UIKit
@testable import SleevePrice

/// Answers image requests from a handler and counts them.
final class ImageStubURLProtocol: URLProtocol, @unchecked Sendable {
    typealias Handler = @Sendable (URLRequest) -> (Int, Data)

    private static let lock = NSLock()
    nonisolated(unsafe) private static var handler: Handler?
    nonisolated(unsafe) private static var count = 0

    static var requestCount: Int {
        lock.withLock { count }
    }

    static func reset(handler: @escaping Handler) {
        lock.withLock {
            self.handler = handler
            count = 0
        }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let handler = Self.lock.withLock { () -> Handler? in
            Self.count += 1
            return Self.handler
        }
        let (status, data) = handler?(request) ?? (404, Data())
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private final class Clock: @unchecked Sendable {
    private let lock = NSLock()
    private var current = Date()

    func advance(by interval: TimeInterval) {
        lock.withLock { current = current.addingTimeInterval(interval) }
    }

    func now() -> Date {
        lock.withLock { current }
    }
}

@Suite(.serialized)
struct ImageCacheTests {
    private let url = URL(string: "https://i.discogs.com/cover.jpg")!
    private let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("ImageCacheTests-\(UUID().uuidString)")

    private static func pngData() -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8))
        return renderer.pngData { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
    }

    private func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ImageStubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    private func makeCache(clock: Clock = Clock()) -> ImageCache {
        ImageCache(session: makeSession(), directory: directory, now: { clock.now() })
    }

    private func storedFileCount() -> Int {
        (try? FileManager.default.contentsOfDirectory(atPath: directory.path).count) ?? 0
    }

    @Test func sameURLLoadedTwiceMakesOneRequest() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let png = Self.pngData()
        ImageStubURLProtocol.reset { _ in (200, png) }
        let cache = makeCache()
        _ = try await cache.image(for: url)
        _ = try await cache.image(for: url)
        #expect(ImageStubURLProtocol.requestCount == 1)
        #expect(cache.cachedImage(for: url) != nil)
    }

    @Test func newInstanceServesStoredImageWithoutRequest() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let png = Self.pngData()
        ImageStubURLProtocol.reset { _ in (200, png) }
        _ = try await makeCache().image(for: url)
        let second = makeCache()
        _ = try await second.image(for: url)
        #expect(ImageStubURLProtocol.requestCount == 1)
    }

    @Test func concurrentLoadsOfOneURLMakeOneRequest() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let png = Self.pngData()
        ImageStubURLProtocol.reset { _ in
            Thread.sleep(forTimeInterval: 0.2)
            return (200, png)
        }
        let cache = makeCache()
        async let first = cache.image(for: url)
        async let second = cache.image(for: url)
        _ = try await (first, second)
        #expect(ImageStubURLProtocol.requestCount == 1)
    }

    @Test func serverErrorThrowsAndStoresNothing() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let png = Self.pngData()
        ImageStubURLProtocol.reset { _ in (500, png) }
        let cache = makeCache()
        await #expect(throws: ImageCache.LoadError.self) {
            _ = try await cache.image(for: url)
        }
        #expect(storedFileCount() == 0)
        #expect(cache.cachedImage(for: url) == nil)
        _ = try? await cache.image(for: url)
        #expect(ImageStubURLProtocol.requestCount == 2)
    }

    @Test func undecodableDataThrowsAndStoresNothing() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        ImageStubURLProtocol.reset { _ in (200, Data("not an image".utf8)) }
        let cache = makeCache()
        await #expect(throws: ImageCache.LoadError.self) {
            _ = try await cache.image(for: url)
        }
        #expect(storedFileCount() == 0)
        #expect(cache.cachedImage(for: url) == nil)
        _ = try? await cache.image(for: url)
        #expect(ImageStubURLProtocol.requestCount == 2)
    }

    @Test func expiredEntryDownloadsAgainOnSameInstance() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let png = Self.pngData()
        ImageStubURLProtocol.reset { _ in (200, png) }
        let clock = Clock()
        let cache = makeCache(clock: clock)
        _ = try await cache.image(for: url)
        clock.advance(by: 6 * 60 * 60 + 1)
        #expect(cache.cachedImage(for: url) == nil)
        _ = try await cache.image(for: url)
        #expect(ImageStubURLProtocol.requestCount == 2)
    }

    @Test func expiredDiskEntryDownloadsAgainOnNewInstance() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let png = Self.pngData()
        ImageStubURLProtocol.reset { _ in (200, png) }
        let clock = Clock()
        _ = try await makeCache(clock: clock).image(for: url)
        clock.advance(by: 6 * 60 * 60 + 1)
        _ = try await makeCache(clock: clock).image(for: url)
        #expect(ImageStubURLProtocol.requestCount == 2)
    }
}
