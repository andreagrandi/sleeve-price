import AVFoundation
import CoreGraphics
import Foundation
import Observation

/// A still photo on its way to recognition. Identity is the id, so routes stay cheap to compare.
struct CapturedPhoto: Hashable, Identifiable {
    let id = UUID()
    let image: CGImage

    init(image: CGImage) {
        self.image = image
    }

    static func == (lhs: CapturedPhoto, rhs: CapturedPhoto) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

/// Drives the camera screen: session lifecycle, torch, focus and the shutter.
@Observable
@MainActor
final class CameraModel {
    private(set) var accessStatus: CameraAccessStatus
    private(set) var isTorchOn = false
    private(set) var isCapturing = false

    private let service: any CaptureService
    private let access: any CameraAccess
    private let onPhoto: @MainActor (CGImage) -> Void
    private var isActive = false
    private var isRunning = false

    init(service: any CaptureService, access: any CameraAccess, onPhoto: @escaping @MainActor (CGImage) -> Void) {
        self.service = service
        self.access = access
        self.onPhoto = onPhoto
        accessStatus = access.status
    }

    /// The camera on a device, and fakes in the Simulator so it never shows a permission alert.
    static func live(onPhoto: @escaping @MainActor (CGImage) -> Void) -> CameraModel {
        #if targetEnvironment(simulator)
        CameraModel(service: FakeCaptureService(), access: FakeCameraAccess(status: .authorized), onPhoto: onPhoto)
        #else
        CameraModel(service: AVCaptureService(), access: AVCameraAccess(), onPhoto: onPhoto)
        #endif
    }

    var previewSession: AVCaptureSession? { service.previewSession }

    /// Asks for camera access the first time, then starts the session if the screen is active.
    func requestAccessIfNeeded() async {
        accessStatus = access.status
        if accessStatus == .notDetermined {
            accessStatus = await access.requestAccess() ? .authorized : .denied
        }
        updateSession()
    }

    /// The session runs only while the camera is the visible screen and access is granted.
    func setActive(_ active: Bool) {
        isActive = active
        updateSession()
    }

    func toggleTorch() {
        guard isRunning else { return }
        setTorch(!isTorchOn)
    }

    func focus(at devicePoint: CGPoint) {
        service.focus(at: devicePoint)
    }

    func capture() async {
        guard isRunning, !isCapturing else { return }
        isCapturing = true
        defer { isCapturing = false }
        guard let image = try? await service.capturePhoto() else { return }
        use(photo: image)
    }

    /// The one way a photo enters recognition, shared by the shutter and the library picker.
    func use(photo: CGImage) {
        onPhoto(photo)
    }

    private func updateSession() {
        let shouldRun = isActive && accessStatus == .authorized
        guard shouldRun != isRunning else { return }
        isRunning = shouldRun
        if shouldRun {
            service.start()
        } else {
            setTorch(false)
            service.stop()
        }
    }

    private func setTorch(_ on: Bool) {
        guard on != isTorchOn else { return }
        isTorchOn = on
        service.setTorch(on)
    }
}
