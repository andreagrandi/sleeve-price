import SwiftUI

/// The main full-width call to action on a screen.
struct PrimaryButton: View {
    enum ImagePlacement {
        case leading
        case trailing
    }

    let title: String
    var systemImage: String?
    var imagePlacement: ImagePlacement = .leading
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                if let systemImage, imagePlacement == .leading {
                    Image(systemName: systemImage).font(.system(size: 20))
                }
                Text(title).spTextStyle(.labelLg)
                if let systemImage, imagePlacement == .trailing {
                    Image(systemName: systemImage).font(.system(size: 20))
                }
            }
            .padding(.horizontal, Spacing.xl)
            .padding(.vertical, Spacing.md)
            .frame(maxWidth: .infinity, minHeight: 52)
            .contentShape(Radius.shape(Radius.md))
        }
        .buttonStyle(
            FilledPressStyle(
                background: Color.sp.primary,
                pressedBackground: Color.sp.primary,
                foreground: Color.sp.onPrimary,
                pressedScale: 0.99,
                pressedOpacity: 0.9
            )
        )
        .clipShape(Radius.shape(Radius.md))
    }
}

#Preview("Light") {
    VStack(spacing: Spacing.lg) {
        PrimaryButton(title: "Type it instead", systemImage: "keyboard", action: {})
        PrimaryButton(title: "Search", systemImage: "arrow.up.right.square", imagePlacement: .trailing, action: {})
        PrimaryButton(title: "Continue", action: {})
    }
    .padding(Spacing.pageMargin)
    .frame(maxHeight: .infinity)
    .background(Color.sp.background)
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    VStack(spacing: Spacing.lg) {
        PrimaryButton(title: "Type it instead", systemImage: "keyboard", action: {})
        PrimaryButton(title: "Search", systemImage: "arrow.up.right.square", imagePlacement: .trailing, action: {})
        PrimaryButton(title: "Continue", action: {})
    }
    .padding(Spacing.pageMargin)
    .frame(maxHeight: .infinity)
    .background(Color.sp.background)
    .preferredColorScheme(.dark)
}
