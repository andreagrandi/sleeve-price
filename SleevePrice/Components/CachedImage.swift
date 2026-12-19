import SwiftUI

/// Shows a remote cover through `ImageCache`, with a plain surface while it loads or if it fails.
struct CachedImage: View {
    let url: URL?
    var cache: ImageCache = .shared

    /// The last download, kept with its URL so a new URL never shows the old cover.
    @State private var loaded: (url: URL, image: UIImage)?

    var body: some View {
        // One view tree in every state, so the image arriving does not restart the task.
        Color.sp.surfaceContainer
            .overlay {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                }
            }
            .task(id: url) { await load() }
    }

    /// A memory hit shows on the first frame, so revisiting a screen has no placeholder flash.
    private var image: UIImage? {
        guard let url else { return nil }
        if let loaded, loaded.url == url { return loaded.image }
        return cache.cachedImage(for: url)
    }

    private func load() async {
        guard let url else { return }
        if let image = try? await cache.image(for: url) {
            loaded = (url, image)
        }
    }
}
