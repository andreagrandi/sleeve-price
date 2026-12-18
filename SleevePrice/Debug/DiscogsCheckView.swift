#if DEBUG
import SleevePriceKit
import SwiftUI

/// A debug screen that runs the Let It Be master search and lists the titles it returns.
struct DiscogsCheckView: View {
    private struct SearchPage: Decodable, Sendable {
        struct Result: Decodable, Sendable, Identifiable {
            let id: Int
            let title: String
        }
        let results: [Result]
    }

    let client: DiscogsClient

    @State private var results: [SearchPage.Result] = []
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Discogs check")
                .spTextStyle(.titleLg)
                .foregroundStyle(Color.sp.onSurface)
                .accessibilityIdentifier("discogsCheck.title")
            if let errorMessage {
                Text(errorMessage)
                    .spTextStyle(.bodyMd)
                    .foregroundStyle(Color.sp.onSurfaceVariant)
                    .accessibilityIdentifier("discogsCheck.error")
            }
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    ForEach(results) { result in
                        Text(result.title)
                            .spTextStyle(.bodyMd)
                            .foregroundStyle(Color.sp.onSurface)
                            .accessibilityIdentifier("discogsCheck.result.\(result.id)")
                    }
                }
            }
        }
        .padding(Spacing.pageMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.sp.background)
        .task { await search() }
    }

    private func search() async {
        let query = [
            URLQueryItem(name: "q", value: "the beatles let it be"),
            URLQueryItem(name: "type", value: "master"),
            URLQueryItem(name: "format", value: "Vinyl"),
            URLQueryItem(name: "per_page", value: "25")
        ]
        do {
            results = try await client.get("/database/search", query: query, as: SearchPage.self).results
        } catch {
            errorMessage = "Search failed: \(error)"
        }
    }
}
#endif
