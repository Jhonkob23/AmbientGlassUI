import SwiftUI

/// Reusable Disney-style anticipation, impact squash-and-stretch, rebound, and wind-up motion math.
///
/// Captures the general physical feel of a double-knock resistance beat followed by a coiled
/// wind-up sway and an effortful breakthrough strike, without coupling to any specific screen,
/// flight trajectory, or list-insertion workflow.
///
/// Always pass `@Environment(\.accessibilityReduceMotion)` into `pose(at:reduceMotion:timing:parameters:)`:
/// when Reduce Motion is enabled, the evaluator returns `.identity` with zero squash, bounce, or sway.
public enum AmbientImpactMotion {
    /// Local transform pose relative to the element's resting impact anchor.
    public struct Pose: Equatable, Sendable {
        public let offsetX: CGFloat
        public let offsetY: CGFloat
        public let scaleX: CGFloat
        public let scaleY: CGFloat
        public let rotationDegrees: Double

        public static let identity = Pose(
            offsetX: 0,
            offsetY: 0,
            scaleX: 1,
            scaleY: 1,
            rotationDegrees: 0
        )

        public init(
            offsetX: CGFloat = 0,
            offsetY: CGFloat = 0,
            scaleX: CGFloat = 1,
            scaleY: CGFloat = 1,
            rotationDegrees: Double = 0
        ) {
            self.offsetX = offsetX
            self.offsetY = offsetY
            self.scaleX = scaleX
            self.scaleY = scaleY
            self.rotationDegrees = rotationDegrees
        }
    }

    /// Discrete beat along the double-knock → wind-up → breakthrough timeline.
    public enum Phase: Equatable, Sendable {
        case idle
        case knock1Impact
        case knock1Rebound
        case knock2Drop
        case knock2Impact
        case knock2Rebound
        case windup
        case breakthroughDive
        case settled
    }

    /// Calibrated durations (in seconds) for each beat of the knock-rebound-breakthrough sequence.
    public struct Timing: Equatable, Sendable {
        public let knock1SquashDuration: TimeInterval
        public let knock1ReboundDuration: TimeInterval
        public let knock2DropDuration: TimeInterval
        public let knock2SquashDuration: TimeInterval
        public let knock2ReboundDuration: TimeInterval
        public let windupDuration: TimeInterval
        public let breakthroughDiveDuration: TimeInterval

        public static let `default` = Timing()

        public init(
            knock1SquashDuration: TimeInterval = 0.08,
            knock1ReboundDuration: TimeInterval = 0.14,
            knock2DropDuration: TimeInterval = 0.10,
            knock2SquashDuration: TimeInterval = 0.08,
            knock2ReboundDuration: TimeInterval = 0.14,
            windupDuration: TimeInterval = 0.30,
            breakthroughDiveDuration: TimeInterval = 0.09
        ) {
            self.knock1SquashDuration = max(0.001, knock1SquashDuration)
            self.knock1ReboundDuration = max(0.001, knock1ReboundDuration)
            self.knock2DropDuration = max(0.001, knock2DropDuration)
            self.knock2SquashDuration = max(0.001, knock2SquashDuration)
            self.knock2ReboundDuration = max(0.001, knock2ReboundDuration)
            self.windupDuration = max(0.001, windupDuration)
            self.breakthroughDiveDuration = max(0.001, breakthroughDiveDuration)
        }

        /// End of Knock #1 impact squash (`0.08 s` default).
        public var knock1SquashEnd: TimeInterval { knock1SquashDuration }
        /// Apex of Knock #1 upward rebound (`0.22 s` default).
        public var knock1ApexTime: TimeInterval { knock1SquashEnd + knock1ReboundDuration }
        /// Contact moment for Knock #2 (`0.32 s` default).
        public var knock2ImpactTime: TimeInterval { knock1ApexTime + knock2DropDuration }
        /// End of Knock #2 impact squash (`0.40 s` default).
        public var knock2SquashEnd: TimeInterval { knock2ImpactTime + knock2SquashDuration }
        /// Apex of Knock #2 higher rebound (`0.54 s` default).
        public var knock2ApexTime: TimeInterval { knock2SquashEnd + knock2ReboundDuration }
        /// End of coiled wind-up anticipation sway (`0.84 s` default).
        public var windupEndTime: TimeInterval { knock2ApexTime + windupDuration }
        /// Contact moment of the final breakthrough strike (`0.93 s` default).
        public var breakthroughTime: TimeInterval { windupEndTime + breakthroughDiveDuration }
        /// Total duration of the full knock-knock-breakthrough sequence.
        public var totalDuration: TimeInterval { breakthroughTime }
    }

    /// Spatial amplitudes and squash/stretch magnitudes for the motion curve.
    public struct Parameters: Equatable, Sendable {
        public let knock1Squash: CGFloat
        public let knock1PressDepth: CGFloat
        public let knock1ReboundHeight: CGFloat
        public let knock2Squash: CGFloat
        public let knock2PressDepth: CGFloat
        public let knock2ReboundHeight: CGFloat
        public let windupLiftBonus: CGFloat
        public let windupCrouchSquash: CGFloat
        public let windupRockDegrees: Double
        public let windupShimmyX: CGFloat
        public let breakthroughStretch: CGFloat
        public let breakthroughSettledScaleY: CGFloat
        public let knock1ReceiverRecoilDepth: CGFloat
        public let knock2ReceiverRecoilDepth: CGFloat
        public let receiverRecoilHoldDuration: TimeInterval

        public static let `default` = Parameters()

        public init(
            knock1Squash: CGFloat = 0.14,
            knock1PressDepth: CGFloat = 2.5,
            knock1ReboundHeight: CGFloat = 18.0,
            knock2Squash: CGFloat = 0.17,
            knock2PressDepth: CGFloat = 3.5,
            knock2ReboundHeight: CGFloat = 26.0,
            windupLiftBonus: CGFloat = 5.0,
            windupCrouchSquash: CGFloat = 0.10,
            windupRockDegrees: Double = 9.0,
            windupShimmyX: CGFloat = 3.5,
            breakthroughStretch: CGFloat = 0.21,
            breakthroughSettledScaleY: CGFloat = 0.84,
            knock1ReceiverRecoilDepth: CGFloat = 6.0,
            knock2ReceiverRecoilDepth: CGFloat = 10.0,
            receiverRecoilHoldDuration: TimeInterval = 0.09
        ) {
            self.knock1Squash = knock1Squash
            self.knock1PressDepth = knock1PressDepth
            self.knock1ReboundHeight = knock1ReboundHeight
            self.knock2Squash = knock2Squash
            self.knock2PressDepth = knock2PressDepth
            self.knock2ReboundHeight = knock2ReboundHeight
            self.windupLiftBonus = windupLiftBonus
            self.windupCrouchSquash = windupCrouchSquash
            self.windupRockDegrees = windupRockDegrees
            self.windupShimmyX = windupShimmyX
            self.breakthroughStretch = breakthroughStretch
            self.breakthroughSettledScaleY = breakthroughSettledScaleY
            self.knock1ReceiverRecoilDepth = knock1ReceiverRecoilDepth
            self.knock2ReceiverRecoilDepth = knock2ReceiverRecoilDepth
            self.receiverRecoilHoldDuration = receiverRecoilHoldDuration
        }
    }

    /// Snappy spring for a receiving surface flinching under a resisted knock.
    public static let recoilPushAnimation: Animation = .spring(response: 0.14, dampingFraction: 0.72)

    /// Elastic spring for a receiving surface snapping back after resisting a knock.
    public static let recoilReturnAnimation: Animation = .spring(response: 0.26, dampingFraction: 0.56)

    /// Computes a volume-preserving `(scaleX, scaleY)` pair (`scaleX * scaleY == 1`)
    /// following Disney's Squash & Stretch principle.
    public static func volumePreservingScale(scaleY: CGFloat) -> (scaleX: CGFloat, scaleY: CGFloat) {
        let clampedY = min(max(scaleY, 0.50), 1.50)
        return (scaleX: 1.0 / clampedY, scaleY: clampedY)
    }

    /// Returns the active motion phase for a given elapsed time since Knock #1 contact.
    public static func phase(at elapsed: TimeInterval, timing: Timing = .default) -> Phase {
        if elapsed < 0 { return .idle }
        if elapsed < timing.knock1SquashEnd { return .knock1Impact }
        if elapsed < timing.knock1ApexTime { return .knock1Rebound }
        if elapsed < timing.knock2ImpactTime { return .knock2Drop }
        if elapsed < timing.knock2SquashEnd { return .knock2Impact }
        if elapsed < timing.knock2ApexTime { return .knock2Rebound }
        if elapsed < timing.windupEndTime { return .windup }
        if elapsed < timing.breakthroughTime { return .breakthroughDive }
        return .settled
    }

    /// Evaluates the local squash/stretch, rebound offset, and wind-up sway pose at `elapsed` seconds
    /// from the first impact contact.
    ///
    /// Returns `.identity` immediately when `reduceMotion` is `true` or `elapsed < 0`.
    public static func pose(
        at elapsed: TimeInterval,
        reduceMotion: Bool = false,
        timing: Timing = .default,
        parameters: Parameters = .default
    ) -> Pose {
        guard !reduceMotion, elapsed >= 0 else { return .identity }

        // 1. Knock #1: volume-preserving impact squash
        if elapsed < timing.knock1SquashEnd {
            let u = elapsed / timing.knock1SquashDuration
            let pulse = sin(u * .pi)
            let scale = volumePreservingScale(scaleY: 1.0 - parameters.knock1Squash * CGFloat(pulse))
            return Pose(
                offsetX: 0,
                offsetY: parameters.knock1PressDepth * CGFloat(pulse),
                scaleX: scale.scaleX,
                scaleY: scale.scaleY,
                rotationDegrees: -2.2 * pulse
            )
        }

        // 2. Knock #1: upward elastic rebound
        if elapsed < timing.knock1ApexTime {
            let u = (elapsed - timing.knock1SquashEnd) / timing.knock1ReboundDuration
            let easeOut = 1.0 - (1.0 - u) * (1.0 - u)
            let stretch = sin(u * .pi)
            let scale = volumePreservingScale(scaleY: 1.0 + 0.06 * CGFloat(stretch))
            return Pose(
                offsetX: 0,
                offsetY: -parameters.knock1ReboundHeight * CGFloat(easeOut),
                scaleX: scale.scaleX,
                scaleY: scale.scaleY,
                rotationDegrees: -2.5 * stretch
            )
        }

        // 3. Drop back down into Knock #2
        if elapsed < timing.knock2ImpactTime {
            let u = (elapsed - timing.knock1ApexTime) / timing.knock2DropDuration
            let fall = u * u
            let stretch = sin(u * .pi)
            let scale = volumePreservingScale(scaleY: 1.0 + 0.06 * CGFloat(stretch))
            return Pose(
                offsetX: 0,
                offsetY: -parameters.knock1ReboundHeight * CGFloat(1.0 - fall),
                scaleX: scale.scaleX,
                scaleY: scale.scaleY,
                rotationDegrees: 1.5 * stretch
            )
        }

        // 4. Knock #2: firmer impact squash
        if elapsed < timing.knock2SquashEnd {
            let u = (elapsed - timing.knock2ImpactTime) / timing.knock2SquashDuration
            let pulse = sin(u * .pi)
            let scale = volumePreservingScale(scaleY: 1.0 - parameters.knock2Squash * CGFloat(pulse))
            return Pose(
                offsetX: 0,
                offsetY: parameters.knock2PressDepth * CGFloat(pulse),
                scaleX: scale.scaleX,
                scaleY: scale.scaleY,
                rotationDegrees: 2.8 * pulse
            )
        }

        // 5. Knock #2: higher rebound to anticipation apex
        if elapsed < timing.knock2ApexTime {
            let u = (elapsed - timing.knock2SquashEnd) / timing.knock2ReboundDuration
            let easeOut = 1.0 - (1.0 - u) * (1.0 - u)
            let stretch = sin(u * .pi)
            let scale = volumePreservingScale(scaleY: 1.0 + 0.07 * CGFloat(stretch))
            return Pose(
                offsetX: 0,
                offsetY: -parameters.knock2ReboundHeight * CGFloat(easeOut),
                scaleX: scale.scaleX,
                scaleY: scale.scaleY,
                rotationDegrees: 2.5 * stretch
            )
        }

        // 6. Wind-up anticipation: determined rocking sway + coiled crouch
        if elapsed < timing.windupEndTime {
            let u = (elapsed - timing.knock2ApexTime) / timing.windupDuration
            let envelope = sin(u * .pi)
            let swayWave = sin(u * 2.5 * .pi)
            let rockDegrees = -parameters.windupRockDegrees * swayWave * envelope
            let shimmyX = -parameters.windupShimmyX * CGFloat(swayWave * envelope)

            let coilT = max(0.0, (u - 0.35) / 0.65)
            let coilEase = coilT * coilT * (3.0 - 2.0 * coilT)
            let scale = volumePreservingScale(scaleY: 1.0 - parameters.windupCrouchSquash * CGFloat(coilEase))
            let liftY = parameters.knock2ReboundHeight + parameters.windupLiftBonus * CGFloat(coilEase)
            return Pose(
                offsetX: shimmyX,
                offsetY: -liftY,
                scaleX: scale.scaleX,
                scaleY: scale.scaleY,
                rotationDegrees: rockDegrees
            )
        }

        // 7. Final effortful dive: accelerated stretch transitioning into breakthrough impact squash
        if elapsed < timing.breakthroughTime {
            let u = (elapsed - timing.windupEndTime) / timing.breakthroughDiveDuration
            let dive = u * u
            let totalDrop = parameters.knock2ReboundHeight + parameters.windupLiftBonus
            let y = -totalDrop * CGFloat(1.0 - dive)
            let crouchY = 1.0 - parameters.windupCrouchSquash
            let peakStretchY = crouchY + parameters.breakthroughStretch
            let sy: CGFloat
            if u < 0.72 {
                let st = u / 0.72
                sy = crouchY + parameters.breakthroughStretch * CGFloat(sin(st * .pi * 0.5))
            } else {
                let sq = (u - 0.72) / 0.28
                sy = peakStretchY - (peakStretchY - parameters.breakthroughSettledScaleY) * CGFloat(sq)
            }
            let scale = volumePreservingScale(scaleY: sy)
            return Pose(
                offsetX: 0,
                offsetY: y,
                scaleX: scale.scaleX,
                scaleY: scale.scaleY,
                rotationDegrees: 0
            )
        }

        // 8. Settled impact compression
        let settled = volumePreservingScale(scaleY: parameters.breakthroughSettledScaleY)
        return Pose(
            offsetX: 0,
            offsetY: 0,
            scaleX: settled.scaleX,
            scaleY: settled.scaleY,
            rotationDegrees: 0
        )
    }
}

public extension View {
    /// Applies an `AmbientImpactMotion.Pose` (volume-preserving scale, rotation, and offset).
    func ambientImpactPose(_ pose: AmbientImpactMotion.Pose) -> some View {
        self
            .scaleEffect(x: pose.scaleX, y: pose.scaleY, anchor: .center)
            .rotationEffect(.degrees(pose.rotationDegrees))
            .offset(x: pose.offsetX, y: pose.offsetY)
    }
}
