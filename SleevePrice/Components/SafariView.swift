import SafariServices
import SwiftUI

/// A URL that can drive `fullScreenCover(item:)`.
struct IdentifiableURL: Identifiable, Hashable {
    let url: URL
    var id: URL { url }
}

/// Shows a web page in a Safari view controller, tinted with the accent colour.
struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = UIColor(Color.sp.accent)
        return controller
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
