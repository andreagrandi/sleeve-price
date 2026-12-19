import SleevePriceKit
import SwiftUI

/// The Pressings section of the result: a heading and one row per vinyl pressing.
struct PressingListView: View {
    let model: ResultModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Pressings")
                .spTextStyle(.headlineMd)
                .foregroundStyle(Color.sp.onSurface)
            switch model.loadState {
            case .idle, .loading:
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.xl)
                    .accessibilityIdentifier("result.pressings.loading")
            case .failed(let message):
                Text(message)
                    .spTextStyle(.bodyMd)
                    .foregroundStyle(Color.sp.onSurfaceVariant)
                    .accessibilityIdentifier("result.pressings.error")
            case .loaded:
                list
            }
        }
    }

    private var list: some View {
        LazyVStack(spacing: 0) {
            ForEach(Array(model.pressings.enumerated()), id: \.element.releaseID) { index, pressing in
                if index > 0 {
                    Rectangle().fill(Color.sp.outlineVariant).frame(height: 1)
                }
                PressingRow(pressing: pressing, priceLine: model.priceLine(for: pressing))
                    .onAppear { model.rowAppeared(releaseID: pressing.releaseID) }
            }
        }
        .background(Color.sp.surfaceContainer)
        .clipShape(Radius.shape(Radius.lg))
        .overlay(Radius.shape(Radius.lg).stroke(Color.sp.outlineVariant, lineWidth: 1))
    }
}
