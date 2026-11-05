# Story 027: Solver screen

> **Epic**: sudoku-apprentice
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 11 (offline solver: enter a puzzle and see the solution step by step, with an explanation for each step)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] The path screen has a Solver entry (touch target at least 48 px) that opens the solver screen; Back returns to the path screen.
- [ ] The player enters a puzzle by typing digits on the board (touch, keyboard or gamepad, reusing `BoardView`), or by pasting an 81-character string (digits, with `.` or `0` for blanks); an invalid string shows an error and changes nothing.
- [ ] Pressing Solve validates the puzzle and shows a clear message for each invalid case: conflicting digits (the conflicting cells highlighted), no solution, or more than one solution.
- [ ] For a valid puzzle the screen steps through the solution: Next and Back buttons (and keyboard/gamepad equivalents), the pattern cells and affected candidates highlighted on the board, and the step's technique name and explanation shown in a panel; the step number out of the total is visible.
- [ ] When the techniques run out, the screen says so, keeps the steps found, and offers a "Show the rest" button that fills the remaining cells, visibly marked as found by trial with no explanation.
- [ ] A Clear button empties the board for a new puzzle; entering a different puzzle resets the steps.
- [ ] All text goes through `tr()` and has `pt_BR` entries; nothing clips or overflows at 540x960 in either language, including long explanations.
- [ ] Retained screenshots in English and `pt_BR` of: the empty board, a step with its explanation, an error message, and the stuck state.

---

## Implementation Notes

- Reuse the lesson screen's layout idea (panel on top, board below) so the solver feels familiar.
- Scroll the explanation panel rather than shrinking the board when text is long.

---

## Out of Scope

- Picture input: story 028 decides whether and how
- Saving solved puzzles or history

---

## Files

- `src/ui/solver/solver_screen.gd`, `src/ui/solver/solver_screen.tscn` (new)
- `src/ui/path/skill_path_screen.gd`, `src/ui/path/skill_path_screen.tscn`
- `src/translations/pt_BR.po`
- `tests/integration/solver/solver_screen_test.gd` (new)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory), but a UI story's retained screenshot is not.*

**Story Type**: UI
**Required evidence**: retained screenshots of each screen state in `production/qa/evidence/story-027-solver-screen/`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-026-solver-engine-with-step-explanations.md`
- Unlocks: None
