import SwiftUI

/// A placeholder bar with a light beam sweeping across it, in the style of the scanning screen.
struct ShimmerView: View {
    var width: CGFloat = 120
    var height: CGFloat = 16
    @State private var sweeping = false

    var body: some View {
        Radius.shape(Radius.sm)
            .fill(Color.sp.surfaceContainerHigh)
            .frame(width: width, height: height)
            .overlay {
                LinearGradient(
                    colors: [.clear, Color.sp.accent.opacity(0.4), .clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: width * 0.6)
                .offset(x: sweeping ? width : -width)
            }
            .clipShape(Radius.shape(Radius.sm))
            .onAppear {
                withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: false)) {
                    sweeping = true
                }
            }
            .accessibilityHidden(true)
    }
}

#Preview("Light") {
    ShimmerView().padding().background(Color.sp.background).preferredColorScheme(.light)
}

#Preview("Dark") {
    ShimmerView().padding().background(Color.sp.background).preferredColorScheme(.dark)
}
