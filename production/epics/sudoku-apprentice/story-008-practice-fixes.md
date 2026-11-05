# Story 008: Practice fixes

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Feature
> **Type**: UI
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 5 (follow-up to story 005: TD-001, TD-002, TD-003 in docs/tech-debt-register.md)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the story 005 review findings (the practice screen corrupts what the player sees in two situations):*

- [ ] Once a practice puzzle is solved, tapping a digit on the pad or a cell on the board does not change the board: every cell keeps its correct digit until the player taps Next puzzle or Finish.
- [ ] Tapping a wrong digit on a cell that already holds a correct entry costs exactly one heart and the cell keeps its previous correct digit (the board and the session agree).
- [ ] Tapping the same correct digit again on the player's own correct entry still clears it, and the session un-records it (existing behaviour kept).
- [ ] `PracticeSession.clear(cell)` and `has_entry(cell)` with a cell index outside 0..80 do nothing / return false and raise no script error.
- [ ] Hearts, hints, restart and completion behave as before: `prototypes/practice-capture/verify_practice.gd` still passes all its checks.
- [ ] A retained screenshot shows a solved board after a tap on the pad (no hole), and a restored correct entry after a wrong digit.

---

## Implementation Notes

- Replace the nested undo (`BoardView.enter_digit` called inside the `digit_placed` handler) with a clean way to set or restore one entry; a small edit to `src/ui/board/board_view.gd` is allowed if it is the cleanest place.
- Record the previous digit before judging the new one so it can be restored.
- Lock the pad and cell taps while the puzzle is solved (the screen already has a `_locked` flag).

---

## Out of Scope

- Hints that use the player's notes (TD-004)
- Keyboard handling (story 011)

---

## Files

- `src/ui/practice/practice_screen.gd`
- `src/features/practice/practice_session.gd`
- `src/ui/board/board_view.gd`
- `prototypes/practice-capture/capture.gd` (two new capture states)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory, never "must exist and pass"), but a UI story's retained screenshot is not.*

**Story Type**: UI
**Required evidence**: retained screenshots in `production/qa/evidence/story-008-practice-fixes/` of a solved board after a tap, and of a restored entry after a wrong digit

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-005-practice-mode.md`
- Unlocks: `production/epics/sudoku-apprentice/story-011-keyboard-control.md`

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 6/6 passing (AC-3 and AC-4 confirmed by the user, not observed on screen)
**Deviations**: Advisory: cell selection stays unlocked after solve. Out of scope: `prototypes/practice-capture/capture.gd` got two new capture states.
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-008-practice-fixes/`
**Reviewed by**: self, no independent review
