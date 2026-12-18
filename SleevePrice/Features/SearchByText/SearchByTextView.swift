import SwiftUI

/// Placeholder for the search by text screen.
struct SearchByTextView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ZStack {
                Text("Search by text")
                    .spTextStyle(.titleLg)
                    .foregroundStyle(Color.sp.onSurface)
                    .accessibilityIdentifier("searchByText.title")
                HStack {
                    Spacer()
                    IconButton(systemImage: "xmark", accessibilityLabel: "Close", action: router.dismissSheet)
                        .accessibilityIdentifier("searchByText.close")
                }
            }
            .padding(.horizontal, Spacing.pageMargin)
            .padding(.vertical, Spacing.sm)
            Spacer()
            Text("Placeholder")
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurfaceVariant)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.sp.background)
    }
}

#Preview("Light") {
    SearchByTextView()
        .environment(AppRouter())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    SearchByTextView()
        .environment(AppRouter())
        .preferredColorScheme(.dark)
}
