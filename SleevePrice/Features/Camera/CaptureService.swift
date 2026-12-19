import AVFoundation
import CoreGraphics
import Foundation

enum CaptureError: Error {
    case unavailable
}

/// The camera as the screen sees it, so tests and the Simulator can swap in a fake.
protocol CaptureService: AnyObject, Sendable {
    /// The session behind the preview, or nil when there is no camera.
    var previewSession: AVCaptureSession? { get }
    func start()
    func stop()
    /// Focuses at a point in the camera's 0...1 coordinate space.
    func focus(at devicePoint: CGPoint)
    func setTorch(_ on: Bool)
    func capturePhoto() async throws -> CGImage
}

/// The back wide camera. Every session change runs on one private serial queue, never on main.
final class AVCaptureService: NSObject, CaptureService, @unchecked Sendable {
    var previewSession: AVCaptureSession? { session }

    private let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "SleevePrice.capture")
    private let output = AVCapturePhotoOutput()
    // Touched only on `queue`.
    private var device: AVCaptureDevice?
    private var isConfigured = false
    private var pending: [Int64: CheckedContinuation<CGImage, any Error>] = [:]

    override init() {
        super.init()
    }

    func start() {
        queue.async { [self] in
            configureIfNeeded()
            guard isConfigured, !session.isRunning else { return }
            session.startRunning()
        }
    }

    func stop() {
        queue.async { [self] in
            guard session.isRunning else { return }
            session.stopRunning()
        }
    }

    func focus(at devicePoint: CGPoint) {
        queue.async { [self] in
            guard let device, (try? device.lockForConfiguration()) != nil else { return }
            defer { device.unlockForConfiguration() }
            if device.isFocusPointOfInterestSupported, device.isFocusModeSupported(.autoFocus) {
                device.focusPointOfInterest = devicePoint
                device.focusMode = .autoFocus
            }
            if device.isExposurePointOfInterestSupported, device.isExposureModeSupported(.autoExpose) {
                device.exposurePointOfInterest = devicePoint
                device.exposureMode = .autoExpose
            }
        }
    }

    func setTorch(_ on: Bool) {
        queue.async { [self] in
            guard let device, device.hasTorch, (try? device.lockForConfiguration()) != nil else { return }
            defer { device.unlockForConfiguration() }
            device.torchMode = on ? .on : .off
        }
    }

    func capturePhoto() async throws -> CGImage {
        try await withCheckedThrowingContinuation { continuation in
            queue.async { [self] in
                guard isConfigured, session.isRunning else {
                    continuation.resume(throwing: CaptureError.unavailable)
                    return
                }
                // The app is portrait only, so photos come out upright without a rotation coordinator.
                if let connection = output.connection(with: .video), connection.isVideoRotationAngleSupported(90) {
                    connection.videoRotationAngle = 90
                }
                let settings = AVCapturePhotoSettings()
                pending[settings.uniqueID] = continuation
                output.capturePhoto(with: settings, delegate: self)
            }
        }
    }

    private func configureIfNeeded() {
        guard !isConfigured,
              let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device) else { return }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .photo
        guard session.canAddInput(input), session.canAddOutput(output) else { return }
        session.addInput(input)
        session.addOutput(output)
        self.device = device
        isConfigured = true
    }
}

extension AVCaptureService: AVCapturePhotoCaptureDelegate {
    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: (any Error)?
    ) {
        let result = Result<CGImage, any Error> {
            if let error { throw error }
            guard let data = photo.fileDataRepresentation() else { throw CaptureError.unavailable }
            return try decodeImage(data: data)
        }
        let id = photo.resolvedSettings.uniqueID
        queue.async { [self] in
            pending.removeValue(forKey: id)?.resume(with: result)
        }
    }
}

/// Records calls and returns a solid-colour image, for unit tests and the Simulator.
final class FakeCaptureService: CaptureService, @unchecked Sendable {
    let previewSession: AVCaptureSession? = nil

    private let lock = NSLock()
    private var state = State()

    private struct State {
        var startCount = 0
        var stopCount = 0
        var torchIsOn = false
        var focusPoint: CGPoint?
        var captureCount = 0
    }

    var startCount: Int { lock.withLock { state.startCount } }
    var stopCount: Int { lock.withLock { state.stopCount } }
    var torchIsOn: Bool { lock.withLock { state.torchIsOn } }
    var focusPoint: CGPoint? { lock.withLock { state.focusPoint } }
    var captureCount: Int { lock.withLock { state.captureCount } }

    /// Delay before `capturePhoto()` returns, so tests can overlap two taps.
    let captureDelay: Duration

    init(captureDelay: Duration = .zero) {
        self.captureDelay = captureDelay
    }

    func start() {
        lock.withLock { state.startCount += 1 }
    }

    func stop() {
        lock.withLock { state.stopCount += 1 }
    }

    func focus(at devicePoint: CGPoint) {
        lock.withLock { state.focusPoint = devicePoint }
    }

    func setTorch(_ on: Bool) {
        lock.withLock { state.torchIsOn = on }
    }

    func capturePhoto() async throws -> CGImage {
        lock.withLock { state.captureCount += 1 }
        if captureDelay > .zero {
            try await Task.sleep(for: captureDelay)
        }
        return try Self.makeImage()
    }

    private static func makeImage() throws -> CGImage {
        guard let context = CGContext(
            data: nil, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { throw CaptureError.unavailable }
        context.setFillColor(CGColor(red: 0.5, green: 0.4, blue: 0.3, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
        guard let image = context.makeImage() else { throw CaptureError.unavailable }
        return image
    }
}
