# Story 047: Pencil icon, Undo and Clear on the practice page

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-19

## Context

**GDD**: `design/game-brief.md`
**Requirement**: user request, 2026-12-19: on the page where the player solves a puzzle, make the pencil button an icon, add an icon button that takes back the moves, and an icon button that clears the puzzle.

**ADR Governing Implementation**: N/A (minimal — no ADRs)

## Acceptance Criteria

- [x] The pencil button is an icon (no text), on every board that shows it.
- [x] An Undo icon button takes back the last move (a digit placed or cleared, or a note change), one at a time.
- [x] A Clear icon button (an X) removes every digit and note the player added (givens stay). Clear is one move: Undo brings everything back, so it needs no confirmation.
- [x] Undo and Clear are on the practice, pack and daily puzzle page only; lessons, drills and the solver keep their boards as they were.
- [x] The practice session stays in step: a digit taken back no longer counts as filled and costs no heart.
- [x] A digit the page rejected (a wrong one) is not an undo step.
- [x] Each button is disabled (greyed) when it has nothing to do, and while the puzzle is finished.
- [x] The tooltips and accessibility names are translatable (`en`, `pt_BR`).

## Out of Scope

- A redo button, keyboard shortcuts for Undo and Clear.

## Files

- `src/ui/board/board_view.gd`, `src/ui/board/board_view.tscn`
- `src/ui/navigation/line_icon.gd` (new icons: pencil, undo, cross)
- `src/ui/practice/practice_screen.tscn`
- `src/translations/en.pot`, `src/translations/pt_BR.po`
- `tests/integration/board/board_undo_clear_test.gd`, `tests/integration/practice/practice_screen_undo_test.gd`

## Test Evidence

**Story Type**: UI
Tests: 16 (13 board, 3 practice page). Screenshots: `production/qa/evidence/story-047-board-edit-tools/`. Real-phone check: not done yet, left for the user.

## Dependencies

- Depends on: None
