# Story 032: Solver screen polish and layout checks

> **Epic**: sudoku-apprentice
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-06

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
- [ ] The screen tells the player that the P key or gamepad Y moves between the board and the button row (TD-039).
- [ ] The no-solution and more-than-one-solution messages are rendered and fit the screen (TD-040).
- [ ] Text scaling, required by `.claude/rules/ui-code.md`, works on this screen and on the picture-import view (TD-040).

---

## Implementation Notes

- A max-width column would also help the other screens, but only the solver screen is in scope here. Note anything else instead of changing it.
- The hint must only show where a keyboard or gamepad is in use, or stay short enough not to crowd a phone screen.

---

## Out of Scope

- The solver engine: story 031
- A shared style helper: story 033

---

## Files

- `src/ui/solver/solver_screen.gd`
- `src/ui/solver/solver_screen.tscn`
- `src/ui/solver/picture_import_view.gd`
- `src/translations/en.pot`, `src/translations/pt_BR.po`
- `production/qa/evidence/story-032-solver-screen-polish/`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory). The look is not.*

**Story Type**: UI
**Required evidence**: retained screenshots in `production/qa/evidence/story-032-solver-screen-polish/` of stepping, wide layout, both messages and scaled text

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-027-solver-screen.md`
- Unlocks: None
