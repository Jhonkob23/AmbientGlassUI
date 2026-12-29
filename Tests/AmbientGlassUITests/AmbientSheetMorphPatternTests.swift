import Testing
@testable import AmbientGlassUI

@Suite("AmbientSheetMorphPattern & Backdrop Metrics")
struct AmbientSheetMorphPatternTests {
    @Test("Default sheet backdrop bottom bleed covers keyboard-dismiss spring settle")
    func defaultBottomBleed() {
        #expect(AmbientSheetBackdropMetrics.bottomBleed == 100)
    }

    @Test("Keyboard handoff delay collapses to zero under Reduce Motion")
    func keyboardHandoffDelayRespectsReduceMotion() {
        #expect(AmbientSheetMorphMotion.keyboardHandoffDelay(reduceMotion: false) == 0.11)
        #expect(AmbientSheetMorphMotion.keyboardHandoffDelay(reduceMotion: true) == 0)
        #expect(AmbientSheetMorphMotion.shouldDeferStepTransitionForKeyboard(isKeyboardActive: true, reduceMotion: false))
        #expect(!AmbientSheetMorphMotion.shouldDeferStepTransitionForKeyboard(isKeyboardActive: false, reduceMotion: false))
        #expect(!AmbientSheetMorphMotion.shouldDeferStepTransitionForKeyboard(isKeyboardActive: true, reduceMotion: true))
    }

    @Test("Sheet aurora freezes during transitions, active keyboard, and secondary create steps while preserving HDR")
    func auroraFreezePolicy() {
        #expect(!AmbientSheetMorphMotion.shouldFreezeSheetAurora(
            isEditing: false,
            isPrimaryStep: true,
            isStepTransitioning: false,
            isKeyboardActive: false
        ))
        #expect(AmbientSheetMorphMotion.shouldFreezeSheetAurora(
            isEditing: false,
            isPrimaryStep: true,
            isStepTransitioning: false,
            isKeyboardActive: true
        ))
        #expect(AmbientSheetMorphMotion.shouldFreezeSheetAurora(
            isEditing: false,
            isPrimaryStep: false,
            isStepTransitioning: false,
            isKeyboardActive: false
        ))
        #expect(AmbientSheetMorphMotion.shouldFreezeSheetAurora(
            isEditing: true,
            isPrimaryStep: true,
            isStepTransitioning: true,
            isKeyboardActive: false
        ))
        #expect(!AmbientSheetMorphMotion.shouldFreezeSheetAurora(
            isEditing: true,
            isPrimaryStep: true,
            isStepTransitioning: false,
            isKeyboardActive: false
        ))
    }
}
