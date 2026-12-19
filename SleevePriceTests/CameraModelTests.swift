import CoreGraphics
import Testing
@testable import SleevePrice

@MainActor
struct CameraModelTests {
    private final class PhotoLog {
        var photos: [CGImage] = []
    }

    private func makeModel(
        status: CameraAccessStatus = .authorized,
        grantsAccess: Bool = true,
        service: FakeCaptureService = FakeCaptureService(),
        log: PhotoLog = PhotoLog()
    ) -> CameraModel {
        CameraModel(
            service: service,
            access: FakeCameraAccess(status: status, grantsAccess: grantsAccess),
            onPhoto: { log.photos.append($0) }
        )
    }

    @Test func shutterProducesExactlyOnePhoto() async {
        let service = FakeCaptureService()
        let log = PhotoLog()
        let model = makeModel(service: service, log: log)
        model.setActive(true)
        await model.capture()
        #expect(service.captureCount == 1)
        #expect(log.photos.count == 1)
    }

    @Test func secondTapDuringCaptureIsIgnored() async {
        let service = FakeCaptureService(captureDelay: .milliseconds(200))
        let log = PhotoLog()
        let model = makeModel(service: service, log: log)
        model.setActive(true)
        async let first: Void = model.capture()
        await Task.yield()
        await model.capture()
        await first
        #expect(service.captureCount == 1)
        #expect(log.photos.count == 1)
    }

    @Test func shutterDoesNothingWhileSessionIsStopped() async {
        let service = FakeCaptureService()
        let log = PhotoLog()
        let model = makeModel(service: service, log: log)
        await model.capture()
        #expect(service.captureCount == 0)
        #expect(log.photos.isEmpty)
    }

    @Test func usePhotoHandsTheImageToTheHandler() throws {
        let log = PhotoLog()
        let model = makeModel(log: log)
        let image = try #require(
            CGContext(
                data: nil, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )?.makeImage()
        )
        model.use(photo: image)
        #expect(log.photos.count == 1)
    }

    @Test func sessionStopsInBackgroundAndStartsOnReturn() {
        let service = FakeCaptureService()
        let model = makeModel(service: service)
        model.setActive(true)
        #expect(service.startCount == 1)
        model.setActive(false)
        #expect(service.stopCount == 1)
        model.setActive(true)
        #expect(service.startCount == 2)
    }

    @Test func repeatedActiveStateDoesNotRepeatStartOrStop() {
        let service = FakeCaptureService()
        let model = makeModel(service: service)
        model.setActive(true)
        model.setActive(true)
        model.setActive(false)
        model.setActive(false)
        #expect(service.startCount == 1)
        #expect(service.stopCount == 1)
    }

    @Test func sessionDoesNotStartWhenAccessIsDenied() async {
        let service = FakeCaptureService()
        let model = makeModel(status: .denied, service: service)
        model.setActive(true)
        await model.requestAccessIfNeeded()
        #expect(service.startCount == 0)
    }

    @Test func sessionWaitsForAccessThenStartsAfterGrant() async {
        let service = FakeCaptureService()
        let model = makeModel(status: .notDetermined, service: service)
        model.setActive(true)
        #expect(service.startCount == 0)
        await model.requestAccessIfNeeded()
        #expect(model.accessStatus == .authorized)
        #expect(service.startCount == 1)
    }

    @Test func refusedPromptKeepsSessionStopped() async {
        let service = FakeCaptureService()
        let model = makeModel(status: .notDetermined, grantsAccess: false, service: service)
        model.setActive(true)
        await model.requestAccessIfNeeded()
        #expect(model.accessStatus == .denied)
        #expect(service.startCount == 0)
    }

    @Test func torchTurnsOffWhenTheCameraBecomesInactive() {
        let service = FakeCaptureService()
        let model = makeModel(service: service)
        model.setActive(true)
        model.toggleTorch()
        #expect(model.isTorchOn)
        #expect(service.torchIsOn)
        model.setActive(false)
        #expect(!model.isTorchOn)
        #expect(!service.torchIsOn)
    }

    @Test func focusForwardsTheDevicePoint() {
        let service = FakeCaptureService()
        let model = makeModel(service: service)
        model.focus(at: CGPoint(x: 0.25, y: 0.75))
        #expect(service.focusPoint == CGPoint(x: 0.25, y: 0.75))
    }

    @Test func deniedAccessKeepsSessionStopped() async {
        let service = FakeCaptureService()
        let model = makeModel(status: .denied, service: service)
        model.setActive(true)
        await model.requestAccessIfNeeded()
        #expect(model.accessStatus == .denied)
        #expect(service.startCount == 0)
    }

    @Test func grantInSettingsStartsSessionOnRefresh() async {
        let service = FakeCaptureService()
        let access = FakeCameraAccess(status: .denied)
        let model = CameraModel(service: service, access: access, onPhoto: { _ in })
        model.setActive(true)
        await model.requestAccessIfNeeded()
        #expect(service.startCount == 0)
        access.status = .authorized
        model.refreshAccess()
        #expect(model.accessStatus == .authorized)
        #expect(service.startCount == 1)
    }

    @Test func revokingAccessStopsTheSessionOnRefresh() {
        let service = FakeCaptureService()
        let access = FakeCameraAccess(status: .authorized)
        let model = CameraModel(service: service, access: access, onPhoto: { _ in })
        model.setActive(true)
        access.status = .denied
        model.refreshAccess()
        #expect(model.accessStatus == .denied)
        #expect(service.stopCount == 1)
    }
}
