import AVFoundation
import CoreGraphics
import Foundation
import Observation
import UIKit

/// A still photo on its way to recognition. Identity is the id, so routes stay cheap to compare.
struct CapturedPhoto: Hashable, Identifiable {
    let id = UUID()
    /// The whole shot, shown on the reading screen.
    let display: CGImage
    /// What recognition and the confirm screen use: the guide crop for a shutter photo, else the whole shot.
    let recognition: CGImage
    /// The guide's rect in `display` pixels, so the reading screen can put the sleeve inside its scan frame.
    let focus: CGRect

    init(display: CGImage, recognition: CGImage, focus: CGRect) {
        self.display = display
        self.recognition = recognition
        self.focus = focus
    }

    /// An uncropped photo, as from the library: the whole image is the focus.
    init(image: CGImage) {
        self.init(
            display: image,
            recognition: image,
            focus: CGRect(x: 0, y: 0, width: image.width, height: image.height)
        )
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
    private(set) var latestPhoto: UIImage?

    private let service: any CaptureService
    private let access: any CameraAccess
    private let latestPhotoSource: any LatestPhotoThumbnail
    private let onPhoto: @MainActor (CapturedPhoto) -> Void
    private var isActive = false
    private var isRunning = false
    private var guide: (rect: CGRect, previewSize: CGSize)?

    init(
        service: any CaptureService,
        access: any CameraAccess,
        latestPhoto: any LatestPhotoThumbnail = NoLatestPhoto(),
        onPhoto: @escaping @MainActor (CapturedPhoto) -> Void
    ) {
        self.service = service
        self.access = access
        latestPhotoSource = latestPhoto
        self.onPhoto = onPhoto
        accessStatus = access.status
    }

    /// The camera on a device, and fakes in the Simulator so it never shows a permission alert.
    /// Debug builds accept `-CameraAccessDenied` to show the denied screen on either.
    static func live(onPhoto: @escaping @MainActor (CapturedPhoto) -> Void) -> CameraModel {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-CameraAccessDenied") {
            return CameraModel(service: FakeCaptureService(), access: FakeCameraAccess(status: .denied), onPhoto: onPhoto)
        }
        #endif
        #if targetEnvironment(simulator)
        return CameraModel(service: FakeCaptureService(), access: FakeCameraAccess(status: .authorized), latestPhoto: PhotoKitLatestPhoto(), onPhoto: onPhoto)
        #else
        return CameraModel(service: AVCaptureService(), access: AVCameraAccess(), latestPhoto: PhotoKitLatestPhoto(), onPhoto: onPhoto)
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

    /// Re-reads the permission without prompting, so a grant made in Settings starts the session on return.
    func refreshAccess() {
        accessStatus = access.status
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
        use(photo: photoCroppedToGuide(image))
    }

    /// Records where the frame guide sits in the preview, so the shutter photo can match what the user framed.
    func setGuide(_ guide: CGRect, in previewSize: CGSize) {
        self.guide = (guide, previewSize)
    }

    private func photoCroppedToGuide(_ image: CGImage) -> CapturedPhoto {
        let size = CGSize(width: image.width, height: image.height)
        guard let guide,
              let cropRect = GuideCrop.pixelRect(guide: guide.rect, previewSize: guide.previewSize, imageSize: size),
              let focus = GuideCrop.pixelRect(guide: guide.rect, previewSize: guide.previewSize, imageSize: size, margin: 0),
              let cropped = image.cropping(to: cropRect) else { return CapturedPhoto(image: image) }
        return CapturedPhoto(display: image, recognition: cropped, focus: focus)
    }

    /// Feeds a library pick into recognition. A failed load or an undecodable file leaves the user on the camera.
    func usePickedPhoto(load: () async throws -> Data?) async {
        guard let data = try? await load(), let image = try? decodeImage(data: data) else { return }
        use(photo: CapturedPhoto(image: image))
    }

    /// Updates the library button thumbnail, if the user already allows photo access.
    func refreshLatestPhoto() async {
        latestPhoto = await latestPhotoSource.load()
    }

    /// The one way a photo enters recognition, shared by the shutter and the library picker.
    func use(photo: CapturedPhoto) {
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
