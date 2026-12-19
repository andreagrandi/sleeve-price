import SwiftUI

/// Shows the captured photo with a scanning beam while the cover is read.
struct ReadingCoverView: View {
    @State private var model: ReadingCoverModel
    @State private var beamAtBottom = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(model: ReadingCoverModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Image(model.photo.image, scale: 1, label: Text("Captured cover"))
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .overlay(Color.black.opacity(0.65).ignoresSafeArea())
                .accessibilityIdentifier("reading.photo")
            VStack(spacing: Spacing.xl) {
                topBar
                Spacer(minLength: 0)
                scanFrame
                progressPill
                Spacer(minLength: 0)
                cancelButton
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.colorScheme, .dark)
        .onAppear { model.start() }
        .onDisappear { model.stop() }
    }

    private var topBar: some View {
        HStack {
            HStack(spacing: Spacing.sm) {
                Circle().fill(Color.sp.accent).frame(width: 10, height: 10)
                Text("Sleeve Price")
                    .spTextStyle(.titleMd)
                    .foregroundStyle(Color.sp.onSurface)
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.xs)
            .background(Color.black.opacity(0.8), in: Radius.full)
            .overlay(Radius.full.stroke(Color.sp.outlineVariant, lineWidth: 1))
            Spacer()
        }
        .padding(.horizontal, Spacing.pageMargin)
        .padding(.vertical, Spacing.sm)
    }

    private var scanFrame: some View {
        GeometryReader { proxy in
            let beamHeight: CGFloat = 96
            ZStack(alignment: .top) {
                LinearGradient(
                    colors: [.clear, Color.sp.accent.opacity(0.4), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: beamHeight)
                .offset(y: beamAtBottom ? proxy.size.height - beamHeight : 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 300)
        .background(Color.black.opacity(0.2))
        .clipShape(Radius.shape(Radius.lg))
        .overlay(Radius.shape(Radius.lg).strokeBorder(Color.sp.accent, lineWidth: 2))
        .padding(.horizontal, Spacing.xl)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                beamAtBottom = true
            }
        }
    }

    private var progressPill: some View {
        HStack(spacing: Spacing.md) {
            // A static icon, because the scan beam is the only looping animation the design system allows.
            Image(systemName: "text.viewfinder")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color.sp.accentBright)
                .accessibilityHidden(true)
            Text("Reading the cover…")
                .spTextStyle(.titleMd)
                .foregroundStyle(Color.sp.onSurface)
                .accessibilityIdentifier("reading.progress")
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.md)
        .background(Color.sp.surfaceContainer.opacity(0.95), in: Radius.full)
        .overlay(Radius.full.stroke(Color.sp.outlineVariant, lineWidth: 1))
    }

    private var cancelButton: some View {
        SecondaryButton(title: "Cancel", action: model.cancel)
            .frame(maxWidth: 200)
            .accessibilityIdentifier("reading.cancel")
            .padding(.bottom, Spacing.section)
    }
}
