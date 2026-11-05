# Story 027: Solver screen

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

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

- `src/ui/solver/solver_screen.gd`, `src/ui/solver/solver_screen.tscn` (new: `SolverScreen`)
- `src/ui/path/skill_path_screen.gd`, `src/ui/path/skill_path_screen.tscn` (Solver entry)
- `src/translations/pt_BR.po` (19 entries)
- `src/translations/en.pot` (outside the original list: the same 19 msgids)
- `src/ui/board/board_view.gd` (outside the original list: `mark_cells` for trial cells; `show_pencil_toggle`; `board_pencil` ignored when the toggle is hidden)
- `src/ui/board/cell_view.gd` (outside the original list: marked look; note font fits the cell height, so lesson cells use 15 instead of 16 at 540x960, fixing a clipped bottom candidate row there too)
- `tests/integration/solver/solver_screen_test.gd` (new)
- `tests/integration/path/skill_path_touch_test.gd` (outside the original list: 1 touch test for the Solver)
- `production/qa/evidence/story-027-solver-screen/` (12 screenshots at 540x960, stamp)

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

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 8/8 passing (none deferred)
**Deviations**: the step-back button is labelled "Previous" instead of "Back" (the flow header already has a Back button that leaves the screen); approved by the user. Files outside the original list: `src/ui/board/board_view.gd` and `cell_view.gd` (trial-cell look, hidden pencil toggle, note font fitted to the cell height), `src/translations/en.pot`, `tests/integration/path/skill_path_touch_test.gd`. Fitting the note font changes lesson candidates from 16 to 15 at 540x960, which fixes a bottom-row clip that already existed there. Gamepad/keyboard reach every button through the `board_pencil` action (P / gamepad Y) switching between board and button row; up/down scroll the explanation while stepping; paste is disabled while stepping. Explanations re-solve on a language change (TD-034 handled). Fixed during review: clipped notes in 50 px cells, unreachable buttons by pad, explanation not scrollable by keys/pad, paste-field focus, button padding, paste-field style, a cut-off "Editar" label. Advisory items logged as TD-038 to TD-040: an intermittent failure of the older touch test `test_mouse_tap_on_locked_node_shows_message` (2 of 12 windowed runs, cause unconfirmed), minor solver-screen polish, and the no-solution / multiple-solution messages and text scaling not checked on screen.
**Test Evidence**: 12 screenshots `production/qa/evidence/story-027-solver-screen/01-12*.png` rendered in an exact 540x960 viewport in English and pt_BR (no control outside the viewport, no button narrower than its text, notes fit), with stamp; `tests/integration/solver/solver_screen_test.gd` (25 tests) and 1 windowed touch test; full headless suite 390 cases, 0 failures, 9 skipped (touch tests, passing windowed)
**Reviewed by**: self, no independent review
