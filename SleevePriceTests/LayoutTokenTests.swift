import CoreGraphics
import Testing
@testable import SleevePrice

struct LayoutTokenTests {
    @Test func spacingMatchesDesignSystem() {
        #expect(Spacing.xs == 4)
        #expect(Spacing.sm == 8)
        #expect(Spacing.md == 12)
        #expect(Spacing.lg == 16)
        #expect(Spacing.xl == 24)
        #expect(Spacing.section == 32)
        #expect(Spacing.pageMargin == 16)
    }

    @Test func radiusMatchesDesignSystem() {
        #expect(Radius.sm == 8)
        #expect(Radius.md == 12)
        #expect(Radius.lg == 16)
        #expect(Radius.xl == 24)
    }

    @Test func radiusShapeUsesContinuousCorners() {
        let shape = Radius.shape(Radius.lg)
        #expect(shape.cornerSize == CGSize(width: 16, height: 16))
        #expect(shape.style == .continuous)
        #expect(Radius.full.style == .continuous)
    }

    @Test func motionDurationsMatchDesignSystem() {
        #expect(Motion.stateChangeDuration == 0.1)
        #expect(Motion.surfaceEnterDuration == 0.25)
        #expect(Motion.surfaceExitDuration == 0.15)
    }

    @Test func motionCurvesMatchDesignSystem() {
        #expect(Motion.surfaceEnterCurve == Motion.Bezier(x1: 0.2, y1: 0, x2: 0, y2: 1))
        #expect(Motion.surfaceExitCurve == Motion.Bezier(x1: 0.3, y1: 0, x2: 1, y2: 1))
    }
}
