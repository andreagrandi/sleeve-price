import SwiftUI

/// Motion tokens. Durations are in seconds, curves are cubic Bezier control points.
enum Motion {
    struct Bezier: Equatable {
        let x1: Double
        let y1: Double
        let x2: Double
        let y2: Double
    }

    static let stateChangeDuration: Double = 0.100
    static let surfaceEnterDuration: Double = 0.250
    static let surfaceExitDuration: Double = 0.150

    static let surfaceEnterCurve = Bezier(x1: 0.2, y1: 0, x2: 0, y2: 1)
    static let surfaceExitCurve = Bezier(x1: 0.3, y1: 0, x2: 1, y2: 1)

    /// Tap feedback on buttons, chips and rows.
    static let stateChange: Animation = .easeOut(duration: stateChangeDuration)

    /// Overlays and sheets coming in.
    static let surfaceEnter: Animation = .timingCurve(
        surfaceEnterCurve.x1, surfaceEnterCurve.y1, surfaceEnterCurve.x2, surfaceEnterCurve.y2,
        duration: surfaceEnterDuration
    )

    /// Overlays and sheets going out.
    static let surfaceExit: Animation = .timingCurve(
        surfaceExitCurve.x1, surfaceExitCurve.y1, surfaceExitCurve.x2, surfaceExitCurve.y2,
        duration: surfaceExitDuration
    )
}
