import PhotosUI
import SwiftUI

/// The root screen: a live preview with a framing guide, shutter, torch and shortcuts.
struct CameraView: View {
    let model: CameraModel
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @State private var focusPoint: CGPoint?
    @State private var focusTask: Task<Void, Never>?
    @State private var pickedItem: PhotosPickerItem?
    @State private var guideFrame: CGRect?
    @State private var previewFrame: CGRect?

    private var isActive: Bool {
        scenePhase == .active && router.path.isEmpty && router.sheet == nil
    }

    var body: some View {
        ZStack {
            if model.accessStatus == .denied {
                Color.black.ignoresSafeArea()
                VStack(spacing: 0) {
                    topBar
                    deniedView
                }
            } else {
                preview
                scrims
                VStack(spacing: 0) {
                    topBar
                    Spacer(minLength: 0)
                    frameGuide
                    hint
                    Spacer(minLength: 0)
                    typeInstead
                    bottomBar
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        // The screen sits over a camera feed, so it keeps the dark tokens in both colour schemes.
        .environment(\.colorScheme, .dark)
        .onChange(of: isActive, initial: true) { _, active in
            model.setActive(active)
        }
        .onChange(of: guideFrame) { reportGuide() }
        .onChange(of: previewFrame) { reportGuide() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.refreshAccess()
                Task { await model.refreshLatestPhoto() }
            }
        }
        .onChange(of: pickedItem) { _, item in
            Task { await loadPickedPhoto(item) }
        }
        .task { await model.requestAccessIfNeeded() }
        .task { await model.refreshLatestPhoto() }
    }

    private var deniedView: some View {
        StatusView(
            systemImage: "camera.fill",
            title: "Camera access is off",
            message: "Turn on camera access in Settings to scan covers, or type the artist and title instead.",
            primaryAction: .init(
                title: "Open Settings",
                accessibilityIdentifier: "camera.denied.openSettings",
                handler: openAppSettings
            ),
            secondaryAction: .init(
                title: "Type it instead",
                systemImage: "keyboard",
                accessibilityIdentifier: "camera.denied.typeInstead",
                handler: { router.present(.searchByText) }
            )
        )
    }

    private func openAppSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            openURL(url)
        }
    }

    @ViewBuilder
    private var preview: some View {
        if let session = model.previewSession {
            CameraPreview(session: session) { layerPoint, devicePoint in
                model.focus(at: devicePoint)
                showFocusBox(at: layerPoint)
            }
            // In the preview's own space, so the box lands where the layer saw the tap.
            .overlay {
                if let focusPoint {
                    FocusBox()
                        .position(focusPoint)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }
            }
            .ignoresSafeArea()
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { previewFrame = $0 }
        } else {
            // No camera, as in the Simulator: a dark grey keeps the guide and controls readable, where black looked empty.
            Color.sp.surfaceContainerLow.ignoresSafeArea()
        }
    }

    /// Reports the guide in the preview layer's own space. The preview ignores safe areas and the guide does not,
    /// so both are measured globally and the guide is moved by the preview's origin.
    private func reportGuide() {
        guard let guideFrame, let previewFrame else { return }
        let local = guideFrame.offsetBy(dx: -previewFrame.minX, dy: -previewFrame.minY)
        model.setGuide(local, in: previewFrame.size)
    }

    private var scrims: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.black.opacity(0.9), .black.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 128)
            Spacer()
            LinearGradient(colors: [.black.opacity(0.95), .black.opacity(0.7), .clear], startPoint: .bottom, endPoint: .top)
                .frame(height: 176)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var topBar: some View {
        HStack {
            HStack(spacing: Spacing.sm) {
                Circle().fill(Color.sp.accent).frame(width: 10, height: 10)
                Text("Sleeve Price")
                    .spTextStyle(.titleMd)
                    .foregroundStyle(Color.sp.onSurface)
                    .accessibilityIdentifier("camera.title")
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.xs)
            .background(Color.black.opacity(0.75), in: Radius.full)
            .overlay(Radius.full.stroke(Color.sp.outlineVariant, lineWidth: 1))
            Spacer()
            IconButton(systemImage: "gearshape", accessibilityLabel: "Settings", action: router.openSettings)
                .accessibilityIdentifier("camera.settings")
        }
        .padding(.horizontal, Spacing.pageMargin)
        .padding(.vertical, Spacing.sm)
    }

    private var frameGuide: some View {
        ZStack {
            Radius.shape(Radius.lg)
                .strokeBorder(Color.sp.onSurface.opacity(0.85), lineWidth: 2)
            CornerTicks()
                .stroke(Color.sp.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 360)
        .padding(.horizontal, Spacing.pageMargin)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { guideFrame = $0 }
        .allowsHitTesting(false)
        .accessibilityElement()
        .accessibilityLabel("Framing guide")
        .accessibilityIdentifier("camera.frameGuide")
    }

    private var hint: some View {
        Text("Cover or barcode")
            .spTextStyle(.labelMd)
            .foregroundStyle(Color.sp.onSurface)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.sm)
            .background(Color.black.opacity(0.85), in: Radius.full)
            .overlay(Radius.full.stroke(Color.sp.outlineVariant, lineWidth: 1))
            .padding(.top, Spacing.lg)
            .allowsHitTesting(false)
            .accessibilityIdentifier("camera.hint")
    }

    private var typeInstead: some View {
        Button {
            router.present(.searchByText)
        } label: {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "keyboard").font(.system(size: 18))
                Text("Type instead").spTextStyle(.labelMd)
            }
            .foregroundStyle(Color.sp.onSurface)
            .padding(.horizontal, Spacing.lg)
            .frame(minHeight: 44)
            .background(Color.black.opacity(0.8), in: Radius.full)
            .overlay(Radius.full.stroke(Color.sp.outlineVariant, lineWidth: 1))
            .contentShape(Radius.full)
        }
        .accessibilityIdentifier("camera.typeInstead")
    }

    private var bottomBar: some View {
        HStack {
            PhotosPicker(selection: $pickedItem, matching: .images, photoLibrary: .shared()) {
                libraryLabel
            }
            .accessibilityLabel("Choose photo from library")
            .accessibilityIdentifier("camera.library")
            Spacer()
            shutter
            Spacer()
            torch
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.top, Spacing.lg)
        .padding(.bottom, Spacing.lg)
    }

    private var libraryLabel: some View {
        Group {
            if let thumbnail = model.latestPhoto {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "photo.on.rectangle")
                    .font(.system(size: 22))
                    .foregroundStyle(Color.sp.onSurface)
            }
        }
        .frame(width: 48, height: 48)
        .background(Color.sp.surfaceContainerHigh)
        .clipShape(Radius.shape(Radius.md))
        .overlay(Radius.shape(Radius.md).stroke(Color.sp.outlineVariant, lineWidth: 2))
    }

    private func loadPickedPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        // Cleared first so choosing the same photo again fires another change.
        pickedItem = nil
        await model.usePickedPhoto { try await item.loadTransferable(type: Data.self) }
    }

    private var shutter: some View {
        Button {
            Task { await model.capture() }
        } label: {
            Circle()
                .fill(Color.sp.accent)
                .padding(6)
                .frame(width: 80, height: 80)
                .overlay(Circle().strokeBorder(Color.sp.onSurface, lineWidth: 4))
                .contentShape(Circle())
        }
        .buttonStyle(ShutterStyle())
        .accessibilityLabel("Take photo")
        .accessibilityIdentifier("camera.takePhoto")
    }

    private var torch: some View {
        Button(action: model.toggleTorch) {
            Image(systemName: model.isTorchOn ? "bolt.fill" : "bolt.slash.fill")
                .font(.system(size: 22))
                .foregroundStyle(Color.sp.onSurface)
                .frame(width: 48, height: 48)
                .background(Color.sp.surfaceContainerHigh.opacity(0.9), in: Circle())
                .overlay(Circle().stroke(Color.sp.outlineVariant, lineWidth: 1))
        }
        .accessibilityLabel("Torch")
        .accessibilityValue(model.isTorchOn ? "On" : "Off")
        .accessibilityIdentifier("camera.torch")
    }

    private func showFocusBox(at point: CGPoint) {
        focusTask?.cancel()
        withAnimation(Motion.stateChange) { focusPoint = point }
        focusTask = Task {
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            withAnimation(Motion.stateChange) { focusPoint = nil }
        }
    }
}

/// Four L-shaped ticks that sit on the corners of the frame guide.
private struct CornerTicks: Shape {
    func path(in rect: CGRect) -> Path {
        let length: CGFloat = 28
        let radius = Radius.lg
        var path = Path()
        for (corner, dx, dy) in [
            (CGPoint(x: rect.minX, y: rect.minY), 1.0, 1.0),
            (CGPoint(x: rect.maxX, y: rect.minY), -1.0, 1.0),
            (CGPoint(x: rect.minX, y: rect.maxY), 1.0, -1.0),
            (CGPoint(x: rect.maxX, y: rect.maxY), -1.0, -1.0)
        ] {
            path.move(to: CGPoint(x: corner.x + dx * length, y: corner.y))
            path.addLine(to: CGPoint(x: corner.x + dx * radius, y: corner.y))
            path.addQuadCurve(
                to: CGPoint(x: corner.x, y: corner.y + dy * radius),
                control: corner
            )
            path.addLine(to: CGPoint(x: corner.x, y: corner.y + dy * length))
        }
        return path
    }
}

/// The 56pt box that marks where a tap focused.
private struct FocusBox: View {
    var body: some View {
        Rectangle()
            .stroke(Color.sp.warning, lineWidth: 2)
            .frame(width: 56, height: 56)
            .accessibilityHidden(true)
    }
}

private struct ShutterStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(Motion.stateChange, value: configuration.isPressed)
    }
}

#Preview {
    CameraView(
        model: CameraModel(service: FakeCaptureService(), access: FakeCameraAccess(status: .authorized), onPhoto: { _ in })
    )
    .environment(AppRouter())
}
