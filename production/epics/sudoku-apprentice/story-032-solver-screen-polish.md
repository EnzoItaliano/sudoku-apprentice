# Story 032: Solver screen polish and layout checks

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-08

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 11`; tech debt TD-039, TD-040

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] While stepping through a solution, the digit pad no longer looks active (TD-039).
- [ ] The explanation scrollbar matches the app's style instead of Godot's default grey (TD-039).
- [ ] On wide windows, the paste field and buttons stay in a sensible maximum-width column (TD-039).
- [ ] The screen tells the player that the P key moves between the board and the button row (TD-039). Gamepad Y left out: the user decided on 2026-11-06 that this app doesn't need a controller.
- [ ] The no-solution and more-than-one-solution messages are rendered and fit the screen (TD-040).
- [ ] With the whole UI scaled up (1.5x and 2x), this screen and the picture-import view stay readable, and their layout and mouse taps work. The app has no player-facing text-size setting: reworded by the user on 2026-11-06, gap logged as TD-047. Touch scrolling when scaled, keyboard selection going off-screen and the cramped 2x layout are deferred to TD-048, because nothing in the app scales the UI yet (TD-040).

---

## Implementation Notes

- A max-width column would also help the other screens, but only the solver screen is in scope here. Note anything else instead of changing it.
- The hint must only show where a keyboard is in use, or stay short enough not to crowd a phone screen.
- Dimming the digit pad may need a small change in `src/ui/board/board_view.gd`, allowed by the user.

---

## Out of Scope

- The solver engine: story 031
- A shared style helper: story 033

---

## Files

- `src/ui/solver/solver_screen.gd`
- `src/ui/solver/solver_screen.tscn`
- `src/ui/solver/picture_import_view.gd`
- `src/ui/board/board_view.gd`
- `src/translations/en.pot`
- `src/translations/pt_BR.po`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory). The look is not.*

**Story Type**: UI
**Required evidence**: retained screenshots in `production/qa/evidence/story-032-solver-screen-polish/` of stepping, wide layout, both messages and scaled text

**Status**: [x] Created: 24 screenshots in `production/qa/evidence/story-032-solver-screen-polish/`

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-027-solver-screen.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-08
**Criteria**: 6/6 passing (the text-scaling criterion was reworded by the user to layout and mouse taps; touch scrolling when scaled is deferred to TD-048)
**Deviations**: Advisory: most screenshots go through a SubViewport with a forced size; no real-device run and no real touch input; the import view's reading and failure states were not rendered at scale; the new pt_BR hint is a draft for the user to review; the hint is hidden on web builds; the hand-edited `solver_screen.tscn` was not re-saved by the editor. Out of scope: the import view's page scrolling, wrapping buttons and styled scrollbar; `board_view.gd` dimming (allowed by the user); the register (TD-039 and TD-040 closed, TD-047 and TD-048 added).
**Test Evidence**: 24 retained screenshots in `production/qa/evidence/story-032-solver-screen-polish/`; new tests waived at `qa.level: minimal`
**Reviewed by**: self, no independent review
