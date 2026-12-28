import SwiftUI

/// The top row of a pushed screen with a back button, a centred title and an optional trailing view.
struct ScreenHeader<Trailing: View>: View {
    @Environment(AppRouter.self) private var router

    let title: LocalizedStringKey
    let titleIdentifier: String
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        ZStack {
            Text(title)
                .spTextStyle(.titleLg)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 44)
                .foregroundStyle(Color.sp.onSurface)
                .accessibilityIdentifier(titleIdentifier)
            HStack {
                IconButton(systemImage: "arrow.left", accessibilityLabel: "Back", action: router.pop)
                    .accessibilityIdentifier("header.back")
                Spacer()
                trailing()
            }
        }
        .padding(.horizontal, Spacing.pageMargin)
        .padding(.vertical, Spacing.sm)
        .frame(minHeight: 44)
    }
}

extension ScreenHeader where Trailing == EmptyView {
    init(title: LocalizedStringKey, titleIdentifier: String) {
        self.init(title: title, titleIdentifier: titleIdentifier, trailing: { EmptyView() })
    }
}

#Preview("Light") {
    VStack {
        ScreenHeader(title: "Settings", titleIdentifier: "preview.title")
        ScreenHeader(title: "Result", titleIdentifier: "preview.title") {
            IconButton(systemImage: "gearshape", accessibilityLabel: "Settings", action: {})
        }
        Spacer()
    }
    .background(Color.sp.background)
    .environment(AppRouter())
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    VStack {
        ScreenHeader(title: "Settings", titleIdentifier: "preview.title")
        ScreenHeader(title: "Result", titleIdentifier: "preview.title") {
            IconButton(systemImage: "gearshape", accessibilityLabel: "Settings", action: {})
        }
        Spacer()
    }
    .background(Color.sp.background)
    .environment(AppRouter())
    .preferredColorScheme(.dark)
}
