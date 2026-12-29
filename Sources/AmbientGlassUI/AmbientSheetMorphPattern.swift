import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Layout metrics for partial-height sheet presentation backdrops.
public enum AmbientSheetBackdropMetrics {
    /// Bottom over-bleed (in points) applied inside `.presentationBackground` so UIKit's
    /// keyboard-dismiss spring on partial-height sheets never exposes a dark strip above
    /// the sheet's lower rounded corners.
    public static let bottomBleed: CGFloat = 100
}

/// Pure timing and aurora-freeze rules for multi-step Liquid Glass modal sheets.
public enum AmbientSheetMorphMotion {
    /// Short handoff delay (in seconds) between resigning the software keyboard and starting
    /// the Liquid Glass step morph, preventing UIKit keyboard-hide and SwiftUI card transitions
    /// from competing in the same frame.
    public static let keyboardHandoffDelay: TimeInterval = 0.11

    /// Duration (in seconds) to keep the sheet's live aurora paused while the step morph settles.
    public static let auroraUnfreezeDelay: TimeInterval = 0.42

    /// Returns `0` when Reduce Motion is enabled, or `keyboardHandoffDelay` otherwise.
    public static func keyboardHandoffDelay(reduceMotion: Bool) -> TimeInterval {
        reduceMotion ? 0 : keyboardHandoffDelay
    }

    /// Whether a step transition should briefly separate keyboard dismissal from the glass morph.
    public static func shouldDeferStepTransitionForKeyboard(
        isKeyboardActive: Bool,
        reduceMotion: Bool
    ) -> Bool {
        isKeyboardActive && !reduceMotion
    }

    /// Whether the sheet's own 20 Hz aurora `MeshGradient` should pause while preserving full HDR glow.
    /// Pauses during transitions, while the keyboard is active, and on secondary form steps so
    /// Liquid Glass does not resample 20x/sec unnecessarily and battery usage stays low.
    public static func shouldFreezeSheetAurora(
        isEditing: Bool,
        isPrimaryStep: Bool,
        isStepTransitioning: Bool,
        isKeyboardActive: Bool
    ) -> Bool {
        if isStepTransitioning || isKeyboardActive {
            return true
        }
        return !isEditing && !isPrimaryStep
    }
}

private struct AmbientMorphStepLayoutKey: LayoutValueKey {
    static let defaultValue: AnyHashable? = nil
}

/// Sizes a persistent Liquid Glass card strictly to the active step's content from frame 0
/// while placing both outgoing and incoming branches at `.topLeading`.
///
/// Combine with `.ambientMorphStep(_:)` on each branch and `.clipped()` inside a single
/// persistent `AmbientCard` (or `AmbientMorphingGlassCard`) so the glass surface itself is
/// never destroyed or scaled — it smoothly morphs its height while only inner content crossfades.
public struct AmbientGlassMorphLayout<Step: Hashable & Sendable>: Layout {
    public let activeStep: Step

    public init(activeStep: Step) {
        self.activeStep = activeStep
    }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let targetKey = AnyHashable(activeStep)
        guard let target = subviews.first(where: { $0[AmbientMorphStepLayoutKey.self] == targetKey }) ?? subviews.last else {
            return .zero
        }
        return target.sizeThatFits(proposal)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let childProposal = ProposedViewSize(width: bounds.width, height: nil)
        for subview in subviews {
            subview.place(at: bounds.origin, anchor: .topLeading, proposal: childProposal)
        }
    }
}

/// Persistent Liquid Glass card whose surface stays continuously mounted across step changes,
/// smoothly morphing its height on frame 0 via `AmbientGlassMorphLayout` while crossfading
/// its inner content without scaling or recreating the `.glassEffect` lens.
public struct AmbientMorphingGlassCard<Step: Hashable & Sendable, Content: View>: View {
    private let activeStep: Step
    private let cornerRadius: CGFloat
    private let content: Content

    public init(
        activeStep: Step,
        cornerRadius: CGFloat = 18,
        @ViewBuilder content: () -> Content
    ) {
        self.activeStep = activeStep
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    public var body: some View {
        AmbientCard(cornerRadius: cornerRadius) {
            AmbientGlassMorphLayout(activeStep: activeStep) {
                content
            }
            .clipped()
        }
    }
}

private struct AmbientSheetPresentationBackdropModifier<BackdropOverlay: View>: ViewModifier {
    @Environment(\.ambientTheme) private var theme
    @Environment(\.isLiveBackgroundEnabled) private var isLiveBackgroundEnabled
    let isAuroraFrozen: Bool
    let bottomBleed: CGFloat
    let overlay: BackdropOverlay

    func body(content: Content) -> some View {
        content.presentationBackground {
            ZStack {
                if theme.isAmbientGlass {
                    AmbientBackgroundView(theme: theme, isLiveBackgroundEnabled: isLiveBackgroundEnabled)
                        .environment(\.isAmbientChartLiveUpdatesFrozen, isAuroraFrozen)
                } else {
                    #if os(iOS)
                    Color(uiColor: .systemGroupedBackground)
                    #elseif os(macOS)
                    Color(nsColor: .windowBackgroundColor)
                    #else
                    Color.clear
                    #endif
                }
                overlay
            }
            .padding(.bottom, -abs(bottomBleed))
            .ignoresSafeArea()
        }
    }
}

public extension View {
    /// Marks a branch inside `AmbientGlassMorphLayout` / `AmbientMorphingGlassCard` with its
    /// step identity and applies a clean `.opacity` inner crossfade.
    func ambientMorphStep<Step: Hashable>(_ step: Step) -> some View {
        self
            .layoutValue(key: AmbientMorphStepLayoutKey.self, value: AnyHashable(step))
            .transition(.opacity)
    }

    /// Locks a modal sheet's root `VStack` to the top edge and ignores bottom keyboard safe-area
    /// shifting so the sheet header never clips off the top edge when the keyboard dismisses.
    func ambientKeyboardLockedSheetContent() -> some View {
        self
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    /// Renders the theme's `AmbientBackgroundView` (or system grouped background in `.standard`)
    /// on the sheet's `.presentationBackground` container, ignoring all safe areas with a bottom
    /// bleed so partial-height sheets never reveal a dark strip above their lower rounded corners
    /// when the keyboard dismisses.
    func ambientSheetPresentationBackdrop(
        isAuroraFrozen: Bool = false,
        bottomBleed: CGFloat = AmbientSheetBackdropMetrics.bottomBleed
    ) -> some View {
        modifier(
            AmbientSheetPresentationBackdropModifier(
                isAuroraFrozen: isAuroraFrozen,
                bottomBleed: bottomBleed,
                overlay: EmptyView()
            )
        )
    }

    /// Renders the sheet's `.presentationBackground` with an optional full-bleed overlay
    /// (such as a status flood background) that shares the same keyboard-safe bottom bleed.
    func ambientSheetPresentationBackdrop<Overlay: View>(
        isAuroraFrozen: Bool = false,
        bottomBleed: CGFloat = AmbientSheetBackdropMetrics.bottomBleed,
        @ViewBuilder overlay: () -> Overlay
    ) -> some View {
        modifier(
            AmbientSheetPresentationBackdropModifier(
                isAuroraFrozen: isAuroraFrozen,
                bottomBleed: bottomBleed,
                overlay: overlay()
            )
        )
    }
}
