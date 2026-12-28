import CoreGraphics
import Foundation
import Testing
@testable import AmbientGlassUI

@Suite("AmbientZoomSheetMotion, AmbientLiquidBudMotion, AmbientPillFlightMotion & AmbientSpiralDepartureMotion")
struct AmbientPillFlightMotionTests {
    @Test("Zoom sheet keyboard focus delay respects Reduce Motion")
    func zoomSheetKeyboardFocusDelay() {
        #expect(AmbientZoomSheetMotion.keyboardFocusDelay == 0.44)
        #expect(AmbientZoomSheetMotion.keyboardFocusDelay(reduceMotion: false) == 0.44)
        #expect(AmbientZoomSheetMotion.keyboardFocusDelay(reduceMotion: true) == 0)
    }

    @Test("Liquid bud direction matches exact 310° compass bearing (NW)")
    func liquidBudBearing310() {
        let dir = AmbientLiquidBudMotion.unitDirection()
        #expect(abs(dir.x - sin(310.0 * .pi / 180.0)) < 0.0001)
        #expect(abs(dir.y - (-cos(310.0 * .pi / 180.0))) < 0.0001)
        #expect(dir.x < 0)
        #expect(dir.y < 0)

        let origin = AmbientPillFlightMotion.Point(x: 342, y: 740)
        let snap = AmbientLiquidBudMotion.snapOffPoint(from: origin)
        let dx = snap.x - origin.x
        let dy = snap.y - origin.y
        let distance = hypot(dx, dy)
        #expect(abs(distance - AmbientLiquidBudMotion.snapDistance) < 0.001)
    }

    @Test("S-curve is C0/C1-continuous at join, morphs orb into pill on lower turn, and lands on endPoint")
    func sCurveFlightAndOrbToPillMorph() {
        let origin = AmbientPillFlightMotion.Point(x: 342, y: 740)
        let endPoint = AmbientPillFlightMotion.Point(x: 196, y: 310)
        let path = AmbientPillFlightMotion.makeSCurvePath(
            originCenter: origin,
            endPoint: endPoint,
            clampedTargetTop: 295,
            topSafeFloor: 112,
            viewportWidth: 393,
            pillWidth: 164
        )

        #expect(path.lowerSegment.p3 == path.upperSegment.p0)

        let startSample = AmbientPillFlightMotion.sample(
            rawT: 0,
            path: path,
            pillWidth: 164,
            pillHeight: 34
        )
        #expect(abs(startSample.width - AmbientLiquidBudMotion.ballDiameter) < 0.001)
        #expect(abs(startSample.height - AmbientLiquidBudMotion.ballDiameter) < 0.001)
        #expect(startSample.labelOpacity == 0)

        let midMorph = AmbientPillFlightMotion.sample(
            rawT: 0.34,
            path: path,
            pillWidth: 164,
            pillHeight: 34
        )
        #expect(midMorph.width > AmbientLiquidBudMotion.ballDiameter)
        #expect(midMorph.width < 164)
        #expect(midMorph.morphProgress > 0.3 && midMorph.morphProgress < 0.8)

        let endSample = AmbientPillFlightMotion.sample(
            rawT: 1.0,
            path: path,
            pillWidth: 164,
            pillHeight: 34
        )
        #expect(abs(endSample.position.x - endPoint.x) < 0.001)
        #expect(abs(endSample.position.y - endPoint.y) < 0.001)
        #expect(abs(endSample.width - 164) < 0.001)
        #expect(abs(endSample.height - 34) < 0.001)
        #expect(endSample.labelOpacity == 1.0)

        let reducedSample = AmbientPillFlightMotion.sample(
            rawT: 0.1,
            path: path,
            pillWidth: 164,
            pillHeight: 34,
            reduceMotion: true
        )
        #expect(abs(reducedSample.position.x - endPoint.x) < 0.001)
        #expect(reducedSample.rotationDegrees == 0)
        #expect(reducedSample.morphProgress == 1.0)
    }

    @Test("Spiral departure expands from orb, zooms to 1.34x at center, spirals CCW, and exits level right")
    func spiralDeparturePhases() {
        let start = CGPoint(x: 196, y: 360)
        let viewport = CGSize(width: 393, height: 852)
        let pill = CGSize(width: 152, height: 34)
        let timing = AmbientSpiralDepartureMotion.Timing.fromOrb

        let orbStart = AmbientSpiralDepartureMotion.pose(
            elapsed: 0.02,
            startPoint: start,
            viewportSize: viewport,
            pillSize: pill,
            morphFromOrb: true
        )
        #expect(abs(orbStart.width - CGFloat(AmbientLiquidBudMotion.ballDiameter)) < 0.5)
        #expect(orbStart.labelOpacity == 0)

        let zoomPeak = AmbientSpiralDepartureMotion.pose(
            elapsed: timing.centerArriveDuration + timing.zoomDuration * 0.5,
            startPoint: start,
            viewportSize: viewport,
            pillSize: pill,
            morphFromOrb: true
        )
        #expect(abs(zoomPeak.x - viewport.width * 0.5) < 0.5)
        #expect(abs(zoomPeak.y - viewport.height * 0.5) < 0.5)
        #expect(abs(zoomPeak.scaleX - 1.34) < 0.01)
        #expect(abs(zoomPeak.scaleY - 1.34) < 0.01)

        let exitEnd = AmbientSpiralDepartureMotion.pose(
            elapsed: timing.totalDuration,
            startPoint: start,
            viewportSize: viewport,
            pillSize: pill,
            morphFromOrb: true
        )
        #expect(exitEnd.x > viewport.width)
        #expect(exitEnd.rotationDegrees == 0)
        #expect(exitEnd.opacityMultiplier == 0)

        let reduced = AmbientSpiralDepartureMotion.pose(
            elapsed: 0.11,
            startPoint: start,
            viewportSize: viewport,
            pillSize: pill,
            morphFromOrb: true,
            reduceMotion: true
        )
        #expect(reduced.x == start.x)
        #expect(reduced.y == start.y)
        #expect(reduced.scaleX == 1.0)
        #expect(reduced.opacityMultiplier > 0 && reduced.opacityMultiplier < 1)
    }
}
