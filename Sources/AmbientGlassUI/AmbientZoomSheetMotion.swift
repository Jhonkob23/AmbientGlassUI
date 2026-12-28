import SwiftUI

/// Reusable motion constants and modifiers for circular-control ↔ modal sheet zoom transitions.
///
/// Captures two platform constraints discovered on iOS 26/27:
/// 1. `.matchedTransitionSource` only supports `RoundedRectangle` clip shapes (not `Circle`),
///    and must remain **outside** `GlassEffectContainer` / `AmbientGlassContainer` so both open
///    and save-collapse morphs stay pixel-exact.
/// 2. Focusing a `TextField` immediately on sheet appear makes the software keyboard outrun the
///    zoom expansion; waiting `keyboardFocusDelay` lets the sheet finish opening first.
public enum AmbientZoomSheetMotion {
    /// Calibrated delay (in seconds) before programmatically focusing a text field inside a
    /// zoom-presented sheet so the keyboard does not appear before the sheet finishes expanding.
    public static let keyboardFocusDelay: TimeInterval = 0.44

    /// Returns `0` when Reduce Motion is enabled, or `keyboardFocusDelay` otherwise.
    public static func keyboardFocusDelay(reduceMotion: Bool) -> TimeInterval {
        reduceMotion ? 0 : keyboardFocusDelay
    }
}

public extension View {
    /// Marks a circular or rounded floating control as the zoom transition anchor for a sheet.
    ///
    /// Keep this modifier outside `GlassEffectContainer` / `AmbientGlassContainer`. When a
    /// liquid budding overlay is also needed on the same control, mount `GlassEffectContainer`
    /// only in an `.overlay` during the active budding phase.
    @ViewBuilder
    func ambientZoomTransitionSource<ID: Hashable>(
        id: ID?,
        in namespace: Namespace.ID?,
        cornerRadius: CGFloat
    ) -> some View {
        if let id, let namespace {
            self.matchedTransitionSource(id: id, in: namespace) { configuration in
                configuration
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    .background(.clear)
            }
        } else {
            self
        }
    }

    /// Applies the matching iOS zoom presentation transition to a sheet root view.
    /// No-op on macOS or when `sourceID` / `namespace` is `nil`.
    @ViewBuilder
    func ambientZoomSheetTransition<ID: Hashable>(
        sourceID: ID?,
        in namespace: Namespace.ID?
    ) -> some View {
        #if os(iOS)
        if let sourceID, let namespace {
            self.navigationTransition(.zoom(sourceID: sourceID, in: namespace))
        } else {
            self
        }
        #else
        self
        #endif
    }
}
