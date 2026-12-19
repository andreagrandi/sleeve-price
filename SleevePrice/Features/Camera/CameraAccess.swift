import AVFoundation
import Foundation

enum CameraAccessStatus: Equatable, Sendable {
    case notDetermined
    case authorized
    case denied
}

/// Reads and requests camera permission. Restricted counts as denied.
protocol CameraAccess: Sendable {
    var status: CameraAccessStatus { get }
    func requestAccess() async -> Bool
}

struct AVCameraAccess: CameraAccess {
    var status: CameraAccessStatus {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: .authorized
        case .notDetermined: .notDetermined
        case .denied, .restricted: .denied
        @unknown default: .denied
        }
    }

    func requestAccess() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .video)
    }
}

/// Returns a settable status, and a fixed answer when asked.
final class FakeCameraAccess: CameraAccess, @unchecked Sendable {
    private let lock = NSLock()
    private var current: CameraAccessStatus
    private let grantsAccess: Bool

    init(status: CameraAccessStatus, grantsAccess: Bool = true) {
        current = status
        self.grantsAccess = grantsAccess
    }

    var status: CameraAccessStatus {
        get { lock.withLock { current } }
        set { lock.withLock { current = newValue } }
    }

    func requestAccess() async -> Bool {
        grantsAccess
    }
}
