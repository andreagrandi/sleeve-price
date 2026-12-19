import AVFoundation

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

/// Returns a fixed status, and a fixed answer when asked.
struct FakeCameraAccess: CameraAccess {
    var status: CameraAccessStatus
    var grantsAccess = true

    func requestAccess() async -> Bool {
        grantsAccess
    }
}
