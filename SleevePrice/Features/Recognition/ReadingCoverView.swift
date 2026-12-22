import AuthenticationServices
import SwiftUI

/// Shows the captured photo with a scanning beam while the cover is read.
struct ReadingCoverView: View {
    @State private var model: ReadingCoverModel
    @State private var beamAtBottom = false
    @State private var backgroundFrame: CGRect?
    @State private var scanFrameRect: CGRect?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AccountStore.self) private var account
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession

    init(model: ReadingCoverModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ZStack {
            // The photo sits in an overlay, so a photo wider than the screen cannot widen the layout.
            Color.black
                .overlay { photoLayer }
                .clipped()
                .overlay(Color.black.opacity(0.65))
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { backgroundFrame = $0 }
                .ignoresSafeArea()
            VStack(spacing: Spacing.xl) {
                topBar
                Spacer(minLength: 0)
                scanFrame
                if let status = model.status {
                    errorPill(status)
                } else {
                    progressPill
                }
                Spacer(minLength: 0)
                cancelButton
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.colorScheme, .dark)
        .onAppear { model.start() }
        .onDisappear { model.stop() }
    }

    /// The background ignores safe areas and the scan frame does not, so both are measured globally
    /// and the frame is moved by the background's origin. Nothing shows until both are known.
    @ViewBuilder
    private var photoLayer: some View {
        let photo = model.photo
        if let backgroundFrame, let scanFrameRect,
           let frame = ReadingPhotoLayout.imageFrame(
               imageSize: CGSize(width: photo.display.width, height: photo.display.height),
               focus: photo.focus,
               target: scanFrameRect.offsetBy(dx: -backgroundFrame.minX, dy: -backgroundFrame.minY)
           ) {
            Image(photo.display, scale: 1, label: Text("Captured cover"))
                .resizable()
                .frame(width: frame.width, height: frame.height)
                .position(x: frame.midX, y: frame.midY)
                .accessibilityIdentifier("reading.photo")
        }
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
        // Measured before the padding, so the photo lines up with the visible frame.
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { scanFrameRect = $0 }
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

    private var offersSignIn: Bool {
        model.status?.offersSignIn(username: account.username) == true
    }

    private func errorPill(_ status: StatusContent) -> some View {
        VStack(spacing: Spacing.sm) {
            Text(offersSignIn ? status.guestMessage ?? status.message : status.message)
                .spTextStyle(.bodyMd)
                .foregroundStyle(Color.sp.onSurface)
                .accessibilityIdentifier("reading.error")
            if offersSignIn, let message = account.errorMessage {
                Text(message)
                    .spTextStyle(.labelSm)
                    .foregroundStyle(Color.sp.error)
                    .accessibilityIdentifier("status.signInError")
            }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.md)
        .background(Color.sp.surfaceContainer.opacity(0.95), in: Radius.shape(Radius.lg))
        .overlay(Radius.shape(Radius.lg).stroke(Color.sp.outlineVariant, lineWidth: 1))
        .padding(.horizontal, Spacing.xl)
    }

    private var cancelButton: some View {
        VStack(spacing: Spacing.md) {
            if offersSignIn {
                PrimaryButton(title: "Sign in to Discogs", action: signIn)
                    .disabled(account.isSigningIn)
                    .accessibilityIdentifier("reading.signIn")
                SecondaryButton(title: "Try again", action: model.retry)
                    .accessibilityIdentifier("reading.retry")
            } else if model.status != nil {
                PrimaryButton(title: "Try again", action: model.retry)
                    .accessibilityIdentifier("reading.retry")
            }
            SecondaryButton(title: "Cancel", action: model.cancel)
                .accessibilityIdentifier("reading.cancel")
        }
        // "Sign in to Discogs" needs a wider column to stay on one line at large text sizes.
        .frame(maxWidth: offersSignIn ? 260 : 200)
        .padding(.bottom, Spacing.section)
    }

    private func signIn() {
        Task {
            await model.retry(afterSignIn: {
                await account.signIn(authorize: webAuthenticationSession.openSignInPage)
            })
        }
    }
}
