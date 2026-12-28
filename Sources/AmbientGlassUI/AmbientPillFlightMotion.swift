import SwiftUI

// MARK: - Liquid Glass Droplet Budding

/// Reusable geometry, timing, and Liquid Glass budding pattern for detaching a small droplet
/// from a circular floating control along a configurable compass bearing (default `310°` NW).
///
/// Mount `ambientLiquidBudOverlay(...)` strictly while budding is active so the host control's
/// `.ambientZoomTransitionSource(...)` remains outside `GlassEffectContainer` at rest.
public enum AmbientLiquidBudMotion {
    /// Default compass bearing (0° = North/Up, 90° = East/Right, 270° = West/Left, 310° = NW).
    public static let defaultBearingDegrees: Double = 310.0

    /// Diameter (pt) of the detached droplet before it morphs into a pill.
    public static let ballDiameter: Double = 24.0

    /// Center-to-center distance (pt) along `bearingDegrees` where the Liquid Glass meniscus
    /// finishes pinching off and hands off to free flight.
    public static let snapDistance: Double = 78.0

    /// Duration (seconds) of the calm liquid pinch-off separation.
    public static let budDuration: TimeInterval = 0.72

    /// `GlassEffectContainer` spacing calibrated for a visible liquid bridge between a ~62 pt
    /// circular control and a `24 pt` droplet.
    public static let containerSpacing: CGFloat = 26.0

    /// Easing curve for the droplet separation along `bearingDegrees`.
    public static var detachAnimation: Animation {
        .timingCurve(0.32, 0.0, 0.72, 0.86, duration: budDuration)
    }

    /// Unit direction vector in screen coordinates (X right, Y down) for a North-0° clockwise bearing.
    public static func unitDirection(bearingDegrees: Double = defaultBearingDegrees) -> AmbientPillFlightMotion.Point {
        let radians = bearingDegrees * .pi / 180.0
        return AmbientPillFlightMotion.Point(x: sin(radians), y: -cos(radians))
    }

    /// Offset from the control's center at `distance` points along `bearingDegrees`.
    public static func budOffset(
        distance: Double,
        bearingDegrees: Double = defaultBearingDegrees
    ) -> AmbientPillFlightMotion.Point {
        let dir = unitDirection(bearingDegrees: bearingDegrees)
        return AmbientPillFlightMotion.Point(x: dir.x * distance, y: dir.y * distance)
    }

    /// Exact screen point where the budding droplet finishes pinching off.
    public static func snapOffPoint(
        from controlCenter: AmbientPillFlightMotion.Point,
        bearingDegrees: Double = defaultBearingDegrees
    ) -> AmbientPillFlightMotion.Point {
        let offset = budOffset(distance: snapDistance, bearingDegrees: bearingDegrees)
        return AmbientPillFlightMotion.Point(x: controlCenter.x + offset.x, y: controlCenter.y + offset.y)
    }
}

public extension View {
    /// Overlays a Liquid Glass droplet budding off a circular control (with automatic `Canvas`
    /// metaball fallback when Liquid Glass is disabled or Reduce Transparency is enabled, and
    /// clean suppression when Reduce Motion is enabled).
    func ambientLiquidBudOverlay(
        isActive: Bool,
        isDetaching: Bool,
        startedAt: Date,
        baseDiameter: CGFloat,
        tint: Color,
        tintOpacity: Double = 0.85,
        bearingDegrees: Double = AmbientLiquidBudMotion.defaultBearingDegrees,
        symbolName: String = "plus",
        symbolFont: Font = .system(size: 24, weight: .semibold),
        symbolColor: Color = .white
    ) -> some View {
        modifier(
            AmbientLiquidBudOverlayModifier(
                isActive: isActive,
                isDetaching: isDetaching,
                startedAt: startedAt,
                baseDiameter: baseDiameter,
                tint: tint,
                tintOpacity: tintOpacity,
                bearingDegrees: bearingDegrees,
                symbolName: symbolName,
                symbolFont: symbolFont,
                symbolColor: symbolColor
            )
        )
    }
}

private struct AmbientLiquidBudOverlayModifier: ViewModifier {
    @Environment(\.isLiquidGlassEnabled) private var isLiquidGlassEnabled
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isActive: Bool
    let isDetaching: Bool
    let startedAt: Date
    let baseDiameter: CGFloat
    let tint: Color
    let tintOpacity: Double
    let bearingDegrees: Double
    let symbolName: String
    let symbolFont: Font
    let symbolColor: Color

    @Namespace private var budNamespace

    private var usesNativeLiquidGlass: Bool {
        if #available(iOS 26.0, macOS 26.0, *) {
            return isLiquidGlassEnabled && !reduceTransparency
        }
        return false
    }

    private var budOffset: CGSize {
        guard isDetaching else { return .zero }
        let offset = AmbientLiquidBudMotion.budOffset(
            distance: AmbientLiquidBudMotion.snapDistance,
            bearingDegrees: bearingDegrees
        )
        return CGSize(width: offset.x, height: offset.y)
    }

    func body(content: Content) -> some View {
        let arenaSize = baseDiameter + 128
        let budDiameter = CGFloat(AmbientLiquidBudMotion.ballDiameter)
        let shouldShow = isActive && !reduceMotion

        content
            .overlay(alignment: .bottomTrailing) {
                if shouldShow {
                    if usesNativeLiquidGlass {
                        if #available(iOS 26.0, macOS 26.0, *) {
                            GlassEffectContainer(spacing: AmbientLiquidBudMotion.containerSpacing) {
                                ZStack(alignment: .bottomTrailing) {
                                    Circle()
                                        .fill(.clear)
                                        .frame(width: budDiameter, height: budDiameter)
                                        .glassEffect(
                                            .regular.tint(tint.opacity(tintOpacity)),
                                            in: .circle
                                        )
                                        .glassEffectID("ambientBudDroplet", in: budNamespace)
                                        .glassEffectTransition(.identity)
                                        .frame(width: baseDiameter, height: baseDiameter, alignment: .center)
                                        .offset(budOffset)
                                        .animation(AmbientLiquidBudMotion.detachAnimation, value: isDetaching)

                                    Image(systemName: symbolName)
                                        .symbolVariant(.none)
                                        .font(symbolFont)
                                        .foregroundStyle(symbolColor)
                                        .frame(width: baseDiameter, height: baseDiameter)
                                        .glassEffect(
                                            .regular.tint(tint.opacity(tintOpacity)),
                                            in: .circle
                                        )
                                        .glassEffectID("ambientBudBase", in: budNamespace)
                                }
                                .frame(width: arenaSize, height: arenaSize, alignment: .bottomTrailing)
                            }
                            .allowsHitTesting(false)
                        }
                    } else {
                        AmbientFallbackMetaballBudOverlay(
                            baseDiameter: baseDiameter,
                            budDiameter: budDiameter,
                            arenaSize: arenaSize,
                            fillColor: tint,
                            bearingDegrees: bearingDegrees,
                            startDate: startedAt
                        )
                        .allowsHitTesting(false)
                    }
                }
            }
    }
}

private struct AmbientFallbackMetaballBudOverlay: View {
    let baseDiameter: CGFloat
    let budDiameter: CGFloat
    let arenaSize: CGFloat
    let fillColor: Color
    let bearingDegrees: Double
    let startDate: Date

    var body: some View {
        TimelineView(.animation) { timeline in
            let elapsed = max(0, timeline.date.timeIntervalSince(startDate))
            let rawT = min(1.0, elapsed / AmbientLiquidBudMotion.budDuration)
            let eased = rawT * rawT * (3.0 - 2.0 * rawT)
            let offset = AmbientLiquidBudMotion.budOffset(
                distance: AmbientLiquidBudMotion.snapDistance * eased,
                bearingDegrees: bearingDegrees
            )
            let center = CGPoint(x: arenaSize - baseDiameter * 0.5, y: arenaSize - baseDiameter * 0.5)
            let orbCenter = CGPoint(x: center.x + CGFloat(offset.x), y: center.y + CGFloat(offset.y))

            Canvas { context, _ in
                context.addFilter(.alphaThreshold(min: 0.52, color: fillColor))
                context.addFilter(.blur(radius: 8.5))
                context.drawLayer { layer in
                    let baseRect = CGRect(
                        x: center.x - baseDiameter * 0.5,
                        y: center.y - baseDiameter * 0.5,
                        width: baseDiameter,
                        height: baseDiameter
                    )
                    let orbRect = CGRect(
                        x: orbCenter.x - budDiameter * 0.5,
                        y: orbCenter.y - budDiameter * 0.5,
                        width: budDiameter,
                        height: budDiameter
                    )
                    layer.fill(Path(ellipseIn: baseRect), with: .color(.white))
                    layer.fill(Path(ellipseIn: orbRect), with: .color(.white))
                }
            }
            .frame(width: arenaSize, height: arenaSize)
        }
    }
}

// MARK: - S-Curve Orb-to-Pill Flight

/// Pure geometry and morph math for a detached orb sweeping through a C¹-continuous S-curve:
/// calm lower bend (morphing from a `24 pt` droplet into a compact pill), then brisk right-rail
/// climb and generous top-left landing arc onto an arbitrary target point.
public enum AmbientPillFlightMotion {
    public struct Point: Equatable, Sendable {
        public let x: Double
        public let y: Double

        public init(x: Double, y: Double) {
            self.x = x
            self.y = y
        }
    }

    public struct CubicSegment: Equatable, Sendable {
        public let p0: Point
        public let p1: Point
        public let p2: Point
        public let p3: Point

        public init(p0: Point, p1: Point, p2: Point, p3: Point) {
            self.p0 = p0
            self.p1 = p1
            self.p2 = p2
            self.p3 = p3
        }

        public func point(at t: Double) -> Point {
            let clamped = min(1.0, max(0.0, t))
            let u = 1.0 - clamped
            let u2 = u * u
            let t2 = clamped * clamped
            let x = u2 * u * p0.x
                + 3.0 * u2 * clamped * p1.x
                + 3.0 * u * t2 * p2.x
                + t2 * clamped * p3.x
            let y = u2 * u * p0.y
                + 3.0 * u2 * clamped * p1.y
                + 3.0 * u * t2 * p2.y
                + t2 * clamped * p3.y
            return Point(x: x, y: y)
        }
    }

    /// C¹-continuous two-segment cubic S-curve.
    public struct SCurvePath: Equatable, Sendable {
        public let lowerSegment: CubicSegment
        public let upperSegment: CubicSegment
        public let splitFraction: Double

        public init(lowerSegment: CubicSegment, upperSegment: CubicSegment, splitFraction: Double = 0.44) {
            self.lowerSegment = lowerSegment
            self.upperSegment = upperSegment
            self.splitFraction = splitFraction
        }

        public func point(at uGlobal: Double) -> Point {
            let u = min(1.0, max(0.0, uGlobal))
            if u <= splitFraction {
                let t = splitFraction > 0 ? u / splitFraction : 0
                return lowerSegment.point(at: t)
            } else {
                let span = max(0.0001, 1.0 - splitFraction)
                let t = (u - splitFraction) / span
                return upperSegment.point(at: t)
            }
        }
    }

    public struct FlightSample: Equatable, Sendable {
        public let position: Point
        public let width: Double
        public let height: Double
        public let morphProgress: Double
        public let labelOpacity: Double
        public let scaleX: Double
        public let scaleY: Double
        public let rotationDegrees: Double
        public let shadowOpacity: Double
    }

    /// Calibrated post-budding flight duration (seconds) from pinch-off to landing.
    public static let flightDuration: TimeInterval = 1.18

    /// Flight fraction where the detached orb begins growing into the pill (at the lower S-bend).
    public static let morphStartFraction: Double = 0.14

    /// Flight fraction where the orb finishes morphing into the full pill before the brisk climb.
    public static let morphEndFraction: Double = 0.48

    /// Builds the two-segment C¹-continuous S-curve from `snapOffPoint(from: originCenter)` to `endPoint`.
    public static func makeSCurvePath(
        originCenter: Point,
        endPoint: Point,
        clampedTargetTop: Double,
        topSafeFloor: Double,
        viewportWidth: Double,
        pillWidth: Double,
        bearingDegrees: Double = AmbientLiquidBudMotion.defaultBearingDegrees
    ) -> SCurvePath {
        let a0 = AmbientLiquidBudMotion.snapOffPoint(from: originCenter, bearingDegrees: bearingDegrees)
        let dir = AmbientLiquidBudMotion.unitDirection(bearingDegrees: bearingDegrees)

        let safeMaxRightX = viewportWidth - 16.0 - pillWidth * 0.50
        let rightRailX = max(endPoint.x + 68.0, min(safeMaxRightX, viewportWidth * 0.85))

        let rawJoinY = min(a0.y - 115.0, max(clampedTargetTop - 25.0, (a0.y + clampedTargetTop) * 0.52))
        let joinY = max(topSafeFloor + 120.0, rawJoinY)
        let joinPoint = Point(x: rightRailX, y: joinY)

        let span1Y = max(90.0, a0.y - joinPoint.y)
        let exitHandle = min(115.0, max(72.0, span1Y * 0.58))
        let a1 = Point(x: a0.x + exitHandle * dir.x, y: a0.y + exitHandle * dir.y)

        let inTanX = 14.0
        let inTanY = -min(95.0, max(55.0, span1Y * 0.42))
        let a2 = Point(x: joinPoint.x - inTanX, y: joinPoint.y - inTanY)

        let outScale = max(1.35, min(2.4, (joinPoint.y - (clampedTargetTop - 135.0)) / max(45.0, -inTanY)))
        let b1X = min(safeMaxRightX + 4.0, joinPoint.x + inTanX * outScale * 0.55)
        let b1Y = max(topSafeFloor + 12.0, joinPoint.y + inTanY * outScale)
        let b1 = Point(x: b1X, y: b1Y)

        let b2 = Point(
            x: endPoint.x - 8.0,
            y: max(topSafeFloor - 18.0, clampedTargetTop - 235.0)
        )

        return SCurvePath(
            lowerSegment: CubicSegment(p0: a0, p1: a1, p2: a2, p3: joinPoint),
            upperSegment: CubicSegment(p0: joinPoint, p1: b1, p2: b2, p3: endPoint),
            splitFraction: 0.44
        )
    }

    /// Evaluates position, orb-to-pill morph, label reveal, rebound, and banking at `rawT` in `0...1`.
    /// When `reduceMotion` is `true`, returns a clean settled pill pose at `path.point(at: 1.0)`.
    public static func sample(
        rawT: Double,
        path: SCurvePath,
        pillWidth: Double,
        pillHeight: Double,
        reduceMotion: Bool = false
    ) -> FlightSample {
        let ballDiameter = AmbientLiquidBudMotion.ballDiameter
        let resolvedPillW = max(ballDiameter, pillWidth)
        let resolvedPillH = max(ballDiameter, pillHeight)

        if reduceMotion {
            return FlightSample(
                position: path.point(at: 1.0),
                width: resolvedPillW,
                height: resolvedPillH,
                morphProgress: 1.0,
                labelOpacity: 1.0,
                scaleX: 1.0,
                scaleY: 1.0,
                rotationDegrees: 0,
                shadowOpacity: 0.12
            )
        }

        let clampedRaw = min(1.0, max(0.0, rawT))
        let uGlobal: Double
        if clampedRaw <= morphEndFraction {
            let local = morphEndFraction > 0 ? clampedRaw / morphEndFraction : 0
            let smooth = 0.5 * (1.0 - cos(.pi * local))
            uGlobal = path.splitFraction * (0.45 * smooth + 0.55 * local)
        } else {
            let local = (clampedRaw - morphEndFraction) / max(0.0001, 1.0 - morphEndFraction)
            let brisk = 1.0 - pow(1.0 - local, 1.65)
            uGlobal = path.splitFraction + (1.0 - path.splitFraction) * (0.65 * brisk + 0.35 * local)
        }
        let position = path.point(at: uGlobal)

        let linearMorph = min(
            1.0,
            max(0.0, (clampedRaw - morphStartFraction) / (morphEndFraction - morphStartFraction))
        )
        let morph = linearMorph * linearMorph * (3.0 - 2.0 * linearMorph)

        let currentWidth = ballDiameter + (resolvedPillW - ballDiameter) * morph
        let currentHeight = ballDiameter + (resolvedPillH - ballDiameter) * morph
        let labelOpacity = min(1.0, max(0.0, (morph - 0.30) / 0.58))

        let snapRebound = sin(min(1.0, clampedRaw / 0.14) * .pi) * 0.05
        let arcLift = 1.0 + sin(clampedRaw * .pi) * 0.04
        let scaleY = arcLift * (1.0 + snapRebound)
        let scaleX = arcLift / (1.0 + snapRebound)

        let rotationDegrees = sin((uGlobal - 0.15) * 2.0 * .pi) * 5.5 * (1.0 - uGlobal * 0.30) * morph
        let shadowOpacity = 0.10 + 0.24 * sin(clampedRaw * .pi)

        return FlightSample(
            position: position,
            width: currentWidth,
            height: currentHeight,
            morphProgress: morph,
            labelOpacity: labelOpacity,
            scaleX: scaleX,
            scaleY: scaleY,
            rotationDegrees: rotationDegrees,
            shadowOpacity: shadowOpacity
        )
    }
}

// MARK: - Symmetric Row Collapse & Spiral Farewell Departure

/// Reusable departure trajectory: optional orb→pill expansion on the way to viewport center,
/// expressive `1.34×` zoom beat, wide counter-clockwise spiral, and level `0°` horizontal exit
/// to the trailing edge.
public enum AmbientSpiralDepartureMotion {
    public struct DeparturePose: Equatable, Sendable {
        public let x: CGFloat
        public let y: CGFloat
        public let width: CGFloat
        public let height: CGFloat
        public let labelOpacity: Double
        public let rotationDegrees: Double
        public let scaleX: CGFloat
        public let scaleY: CGFloat
        public let shadowOpacity: Double
        public let opacityMultiplier: Double
    }

    public struct Timing: Equatable, Sendable {
        public let centerArriveDuration: TimeInterval
        public let zoomDuration: TimeInterval
        public let spiralDuration: TimeInterval
        public let exitDuration: TimeInterval

        public static let fromPill = Timing(
            centerArriveDuration: 0.28,
            zoomDuration: 0.42,
            spiralDuration: 0.86,
            exitDuration: 0.38
        )

        public static let fromOrb = Timing(
            centerArriveDuration: 0.44,
            zoomDuration: 0.42,
            spiralDuration: 0.86,
            exitDuration: 0.38
        )

        public init(
            centerArriveDuration: TimeInterval,
            zoomDuration: TimeInterval = 0.42,
            spiralDuration: TimeInterval = 0.86,
            exitDuration: TimeInterval = 0.38
        ) {
            self.centerArriveDuration = max(0.01, centerArriveDuration)
            self.zoomDuration = max(0.01, zoomDuration)
            self.spiralDuration = max(0.01, spiralDuration)
            self.exitDuration = max(0.01, exitDuration)
        }

        public var zoomEnd: TimeInterval { centerArriveDuration + zoomDuration }
        public var spiralEnd: TimeInterval { zoomEnd + spiralDuration }
        public var totalDuration: TimeInterval { spiralEnd + exitDuration }
    }

    /// Evaluates the spiral farewell pose at `elapsed` seconds.
    /// When `reduceMotion` is `true`, fades out smoothly in place without orbiting or zooming.
    public static func pose(
        elapsed: TimeInterval,
        startPoint: CGPoint,
        viewportSize: CGSize,
        pillSize: CGSize,
        morphFromOrb: Bool = false,
        reduceMotion: Bool = false,
        timing: Timing? = nil
    ) -> DeparturePose {
        let activeTiming = timing ?? (morphFromOrb ? .fromOrb : .fromPill)
        let pillWidth = pillSize.width
        let pillHeight = pillSize.height

        if reduceMotion {
            let fadeDuration: TimeInterval = 0.22
            let opacity = max(0.0, 1.0 - max(0.0, elapsed) / fadeDuration)
            return DeparturePose(
                x: startPoint.x,
                y: startPoint.y,
                width: pillWidth,
                height: pillHeight,
                labelOpacity: 1.0,
                rotationDegrees: 0,
                scaleX: 1.0,
                scaleY: 1.0,
                shadowOpacity: 0.12 * opacity,
                opacityMultiplier: opacity
            )
        }

        let ballDiameter = CGFloat(AmbientLiquidBudMotion.ballDiameter)
        let centerPoint = CGPoint(x: viewportSize.width * 0.50, y: viewportSize.height * 0.50)
        let spiralRadius = min(viewportSize.width * 0.41, 158.0)
        let t = max(0.0, elapsed)

        if t < activeTiming.centerArriveDuration {
            let u = t / activeTiming.centerArriveDuration
            let ease = u < 0.5 ? 2 * u * u : 1 - pow(-2 * u + 2, 2) / 2
            let x = startPoint.x + (centerPoint.x - startPoint.x) * CGFloat(ease)
            let y = startPoint.y + (centerPoint.y - startPoint.y) * CGFloat(ease)

            let currentW: CGFloat
            let currentH: CGFloat
            let labelOpacity: Double
            if morphFromOrb {
                let rawMorph = min(1.0, max(0.0, (u - 0.16) / 0.66))
                let morph = rawMorph * rawMorph * (3.0 - 2.0 * rawMorph)
                currentW = ballDiameter + (pillWidth - ballDiameter) * CGFloat(morph)
                currentH = ballDiameter + (pillHeight - ballDiameter) * CGFloat(morph)
                labelOpacity = min(1.0, max(0.0, (morph - 0.30) / 0.58))
            } else {
                currentW = pillWidth
                currentH = pillHeight
                labelOpacity = 1.0
            }

            return DeparturePose(
                x: x,
                y: y,
                width: currentW,
                height: currentH,
                labelOpacity: labelOpacity,
                rotationDegrees: 0,
                scaleX: 1.0,
                scaleY: 1.0,
                shadowOpacity: 0.24,
                opacityMultiplier: 1.0
            )
        }

        if t < activeTiming.zoomEnd {
            let u = (t - activeTiming.centerArriveDuration) / activeTiming.zoomDuration
            let pulse = sin(u * .pi)
            let s = CGFloat(1.0 + 0.34 * pulse)
            return DeparturePose(
                x: centerPoint.x,
                y: centerPoint.y,
                width: pillWidth,
                height: pillHeight,
                labelOpacity: 1.0,
                rotationDegrees: 0,
                scaleX: s,
                scaleY: s,
                shadowOpacity: 0.24 + 0.18 * pulse,
                opacityMultiplier: 1.0
            )
        }

        if t < activeTiming.spiralEnd {
            let u = (t - activeTiming.zoomEnd) / activeTiming.spiralDuration
            let theta = 2.5 * .pi - 2.0 * .pi * u
            let radius = spiralRadius * CGFloat(sin(u * .pi * 0.5))
            let x = centerPoint.x + radius * CGFloat(cos(theta))
            let y = centerPoint.y + radius * CGFloat(sin(theta))
            let bank = -7.0 * sin(u * .pi)
            return DeparturePose(
                x: x,
                y: y,
                width: pillWidth,
                height: pillHeight,
                labelOpacity: 1.0,
                rotationDegrees: bank,
                scaleX: 1.0,
                scaleY: 1.0,
                shadowOpacity: 0.30,
                opacityMultiplier: 1.0
            )
        }

        let u = min(1.0, (t - activeTiming.spiralEnd) / activeTiming.exitDuration)
        let accel = 0.35 * u + 0.65 * u * u
        let startX = centerPoint.x
        let exitX = viewportSize.width + pillWidth * 0.75 + 24.0
        let x = startX + (exitX - startX) * CGFloat(accel)
        let y = centerPoint.y + spiralRadius
        let fade = u > 0.72 ? max(0.0, 1.0 - (u - 0.72) / 0.28) : 1.0
        return DeparturePose(
            x: x,
            y: y,
            width: pillWidth,
            height: pillHeight,
            labelOpacity: 1.0,
            rotationDegrees: 0,
            scaleX: 1.0,
            scaleY: 1.0,
            shadowOpacity: 0.28 * fade,
            opacityMultiplier: fade
        )
    }
}

public extension View {
    /// Symmetrically collapses a list row toward its center into a `24×24 pt` circular orb
    /// before handing off to `AmbientSpiralDepartureMotion`.
    func ambientRowCollapseToOrb(
        isCollapsing: Bool,
        orbDiameter: CGFloat = CGFloat(AmbientLiquidBudMotion.ballDiameter),
        settledCornerRadius: CGFloat = 14,
        fillColor: Color? = nil
    ) -> some View {
        modifier(
            AmbientRowCollapseToOrbModifier(
                isCollapsing: isCollapsing,
                orbDiameter: orbDiameter,
                settledCornerRadius: settledCornerRadius,
                fillColor: fillColor
            )
        )
    }
}

private struct AmbientRowCollapseToOrbModifier: ViewModifier {
    @Environment(\.ambientTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isCollapsing: Bool
    let orbDiameter: CGFloat
    let settledCornerRadius: CGFloat
    let fillColor: Color?

    @State private var rowSize: CGSize = CGSize(width: 320, height: 56)
    @State private var isCollapsedToOrb = false

    func body(content: Content) -> some View {
        let resolvedFill = fillColor ?? theme.actionFillColor
        let boxWidth = isCollapsedToOrb ? orbDiameter : max(1, rowSize.width)
        let boxHeight = isCollapsedToOrb ? orbDiameter : max(1, rowSize.height)
        let cornerRadius: CGFloat = isCollapsedToOrb ? orbDiameter / 2 : settledCornerRadius

        content
            .onGeometryChange(for: CGSize.self) { proxy in
                proxy.size
            } action: { newSize in
                if newSize.width > 10, newSize.height > 10 {
                    rowSize = newSize
                }
            }
            .opacity(isCollapsedToOrb ? 0 : 1)
            .scaleEffect(isCollapsedToOrb ? (reduceMotion ? 1.0 : 0.86) : 1.0, anchor: .center)
            .mask {
                if isCollapsing && !reduceMotion {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .frame(width: boxWidth, height: boxHeight)
                } else {
                    Rectangle()
                }
            }
            .background {
                if isCollapsing && !reduceMotion {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(resolvedFill.opacity(isCollapsedToOrb ? 1.0 : 0.22))
                        .frame(width: boxWidth, height: boxHeight)
                        .allowsHitTesting(false)
                }
            }
            .onChange(of: isCollapsing) { _, nowCollapsing in
                if nowCollapsing {
                    isCollapsedToOrb = false
                    let anim: Animation = reduceMotion
                        ? .easeOut(duration: 0.16)
                        : .spring(response: 0.34, dampingFraction: 0.84)
                    withAnimation(anim) {
                        isCollapsedToOrb = true
                    }
                } else {
                    isCollapsedToOrb = false
                }
            }
    }
}
