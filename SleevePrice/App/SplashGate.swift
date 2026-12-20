import SwiftUI

/// Shows the splash artwork at launch, then fades to the app.
/// The content is created only after the splash, so the camera prompt never covers the artwork.
struct SplashGate<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var isShowingSplash = !Self.skipsSplash

    private static var skipsSplash: Bool {
        #if DEBUG
        ProcessInfo.processInfo.hasFlag("-UITesting")
        #else
        false
        #endif
    }

    var body: some View {
        ZStack {
            if isShowingSplash {
                SplashView()
                    .transition(.opacity)
            } else {
                content()
                    .transition(.opacity)
            }
        }
        .task {
            guard isShowingSplash else { return }
            try? await Task.sleep(for: .seconds(1.2))
            withAnimation(.easeOut(duration: 0.35)) {
                isShowingSplash = false
            }
        }
    }
}

/// The full-screen artwork. It continues the launch screen, which shows the same background colour.
/// The image spans the full width on the bottom edge, so a taller screen adds plain background above it,
/// and a shorter one crops the empty top, never the wave at the bottom.
struct SplashView: View {
    private static let aspectRatio: CGFloat = 940.0 / 1672.0

    var body: some View {
        GeometryReader { geometry in
            Image("Splash")
                .resizable()
                .frame(width: geometry.size.width, height: geometry.size.width / Self.aspectRatio)
                // The artwork's top rows are a little darker and textured, so a hard edge shows against the flat fill.
                .mask(LinearGradient(
                    stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.06)],
                    startPoint: .top,
                    endPoint: .bottom
                ))
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .bottom)
        }
        .background(Color("launchBackground"))
        .clipped()
        .ignoresSafeArea()
            .accessibilityElement()
            .accessibilityLabel("Sleeve Price. Scan a sleeve. Check the price.")
            .accessibilityIdentifier("splash")
    }
}

#Preview {
    SplashView()
}
