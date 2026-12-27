# AGENTS.md — AmbientGlassUI

## Git & Security Rules
- Public repository: keep commit messages, code comments, and documentation in English.
- Before every push, review `git diff` to ensure zero secrets, tokens, personal data, or local filesystem paths are committed.
- Never use `--force` pushes or rewrite published history.
- Always run `swift test` and verify all tests pass before committing or pushing.

## UI & Controls Rules (Strict)
- **No custom wireframe buttons, FABs, chips, or pills**: Strictly forbidden to build custom buttons, floating action buttons (FABs), filter chips, pills, badges, or input fields with wireframe `strokeBorder` outlines over translucent or muddy multi-layer fills (e.g., `Capsule().fill(...)` + `strokeBorder(...)`, or custom `Circle().fill`/`strokeBorder` inside a button label on top of `.glass` / `.glassEffect`).
- **Native iOS/macOS button styles only**: Every interactive button, filter chip, pill, and FAB must use clean native SwiftUI styles:
  - Inside glass cards (`AmbientCard` / `.ambientGlassCard()`): use `.ambientCapsuleAction(tint:)` (solid semantic fill via native `.buttonStyle(.borderedProminent)` + `.buttonBorderShape(.capsule)` with crisp white text) for action buttons, `.ambientChoiceChip(isSelected:tint:)` for selectable filter/choice chips, and `.ambientSolidBadge(color:)` / `AmbientBadge` for high-contrast pill badges. Never nest `.buttonStyle(.glass)` / `.glassEffect` inside glass cards.
  - Floating controls outside cards (such as circular FABs): use native `.buttonStyle(.glass)` or `.buttonStyle(.glassProminent)` with `.buttonBorderShape(.circle)` / `.buttonBorderShape(.capsule)` (and native `.buttonStyle(.borderedProminent)` fallback when Liquid Glass is disabled or Reduce Transparency is active) with a plain SF Symbol or text label inside — never wrap an extra filled/stroked shape inside the label, so the entire control animates cohesively on press.
- **No decorative `strokeBorder` on small controls**: Keep specular glass borders strictly confined to glass card and floating panel containers (`AmbientGlassCardModifier` / `AmbientFloatingGlassModifier`) when Liquid Glass or Reduce Transparency is active; never add `strokeBorder` to buttons, badges (`AmbientBadge`), chips, pills, or input fields (`ambientInputField()`).
- **Preserve the card system & Liquid Glass toggle**: Keep `AmbientGlassSurfaceMode` (`standard`, `flatSmoked`, `reducedTransparency`, `liquidGlass`) and `AmbientLiquidGlassToggle` intact with unit test coverage.
- **120 Hz Liquid Glass pagers and expanding cards (strict)**:
  - Never animate or change `frame(height:)` / `CGSize` directly on a view carrying `.glassEffect(...)` during interactive swipes or scrolls (changing size forces Metal to rebuild the glass refraction lens every frame and drops ProMotion frame rate). Keep the glass card at its constant full height and perform any height reveal or rounded clipping strictly outside `.ambientGlassCard()`.
  - Never toggle `.glassEffect` between `.identity` and `.clear`/`.regular` on the first pixel of a drag; keep the settled card and its immediate neighbor pager pages warm without mid-gesture glass activation spikes.
  - Keep horizontal swipe pagers outside `AmbientGlassContainer` / `GlassEffectContainer`, and freeze live chart telemetry updates while scrolling or swiping (`.onScrollPhaseChange` / gesture state).
- **Modal sheets & multi-step sheets**:
  - Paint `AmbientBackgroundView(theme: theme).ignoresSafeArea()` (or `Color(uiColor: .systemGroupedBackground).ignoresSafeArea()` in `.standard`) as the first layer of the sheet's root `ZStack` — do not wrap dynamic multi-step sheets in `NavigationStack` or rely solely on `.presentationBackground`, which can lag behind detent height changes.
  - Let the system manage sheet corner radius (do not hardcode `.presentationCornerRadius(32)`), and blur the presenter backdrop behind sheets by `AmbientSheetBackdrop.blurRadius` (`4.5 pt`).
  - Drive compact sheet `.presentationDetents` synchronously from the active step/keyboard state rather than asynchronously from `onGeometryChange` (keep adjacent steps with similar heights on the same detent so top-bar symbol morphing stays 120 Hz).
  - Place multi-step sheet actions in the top header bar as circular controls (`AmbientSheetMotion.topBarButtonDiameter`, `40 pt`) using `.contentTransition(.symbolEffect(.replace))`: left translucent red glass button (`.ambientBackGlassCircleButton()`, `xmark` ↔ `chevron.left`), right solid semantic `.borderedProminent` `.circle` button (`checkmark` for keyboard dismiss / save ↔ `arrow.right` for next step).
  - Animate step cards inside `AmbientGlassContainer` with `.ambientStepCardTransition()` and `AmbientSheetMotion.stepAnimation`, while disabling animation on step header text (`.transaction { $0.animation = nil }`) to prevent title crossfade ghosting.
- **Large-title top headers (two distinct patterns — never mix)**:
  - **Pattern A — System collapsing header** (e.g., RouterPilot): use `.toolbarTitleDisplayMode(.inlineLarge)` inside a `NavigationStack`. At rest the title sits high below the status bar; on scroll it collapses into a compact centered navigation title.
  - **Pattern B — In-scroll large title** (e.g., Lists / Settings): hide the navigation bar (`.toolbar(.hidden, for: .navigationBar)`) and place `AmbientScrollHeaderTitle` directly inside the `ScrollView` or `List` header so the title sits high and scrolls upward with the page.
  - **In-scroll large title with a trailing system glass toolbar button** (e.g., Calendar + filter menu): keep the button in `ToolbarItem(placement: .topBarTrailing)` so it retains native system Liquid Glass and menu morphing; keep the large title inside `ScrollView` so it scrolls with the page, and lift the scroll content into the toolbar row so the title aligns with the button.
  - **Strict prohibitions for headers & toolbars**:
    - Never move a scrolling large title into `.overlay` (overlay aligns it visually but detaches it from scrolling), and never attempt to patch an overlay title with `.onScrollGeometryChange` scroll offsets.
    - Never wrap a toolbar `Menu` / filter pill in `.ambientFloatingGlass(...)` or a custom `.glassEffect(...)` (breaks native Liquid Glass menu morphing).
    - Never place a large progress ring or oversized metric control inside a `ToolbarItem` (system toolbar glass shrinks and clips it).
- **Interactive chips, value pills, and row badges**:
  - Selectable choice chips (`.ambientChoiceChip`) use `.controlSize(.regular)` (`AmbientControlMetrics.choiceChipControlSize`) with `.subheadline` semibold labels, `.footnote` leading icons, and `.subheadline` semibold primary-color group headings.
  - Compact interactive value pills (e.g., time picker triggers) use `.body` text with `12 pt` horizontal padding and `34 pt` minimum height, and popover confirmation circle buttons use `.controlSize(.regular)` with a `15 pt` bold checkmark in a `24×24 pt` frame (`AmbientControlMetrics`).
  - Keep compact row-level metadata badges (`AmbientBadge`) at `.caption2`; do not enlarge them to match interactive choice chips.
- **Anticipation & impact motion (`AmbientImpactMotion`)**:
  - Use `AmbientImpactMotion` for reusable Disney-style volume-preserving squash-and-stretch, double-knock rebound, wind-up sway, receiver recoil springs, and calibrated knock timings. Keep app-specific trajectories, sheet dismissals, list slots, and data mutations in the host app, and always pass `@Environment(\.accessibilityReduceMotion)` so Reduce Motion resolves cleanly to `.identity`.
