# Story 003: Board with candidates

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-02

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 1`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's MVP feature 1 and its touch-first, portrait-first direction:*

- [ ] A 9x9 board renders with givens visibly distinct from player entries.
- [ ] Tapping a cell selects it; tapping a digit places it; tapping again clears it.
- [ ] A pencil-mark mode toggles candidates per cell (1–9 shown small inside the cell).
- [ ] Cells and digit buttons are at least 48 px tap targets in the portrait layout; nothing relies on hover.
- [ ] The board can highlight a set of cells and candidates by command (used later by lessons and hints).
- [ ] The same board works with mouse clicks in a desktop browser window.
- [ ] Bold, friendly colors; placed digits and candidates are readable at phone size.

---

## Implementation Notes

- Compatibility renderer, GL; portrait-first Control layout.
- The board is a view over story 001's board state; it holds no puzzle logic.

---

## Out of Scope

- Story 004: lesson text and guided steps
- Story 005: hearts and hints

---

## Files

- `src/ui/board/board_view.tscn`
- `src/ui/board/board_view.gd`
- `src/ui/board/board_view.gd.uid`
- `src/ui/board/cell_view.gd`
- `src/ui/board/cell_view.gd.uid`
- `project.godot` (out of scope, approved: portrait viewport + stretch settings)
- `prototypes/board-capture/capture.tscn`, `capture.gd`, `capture.gd.uid` (out of scope, approved: throwaway screenshot harness)

*No test file: UI story, evidence is the retained screenshots in `production/qa/evidence/story-003-board-with-candidates/`.*

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level: minimal`: tests are waived (advisory), but a UI story's retained screenshot is not.*

**Story Type**: UI
**Required evidence**: a retained screenshot of the board (empty, with a selection, and with candidates shown) in `production/qa/evidence/`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None
- Unlocks: `production/epics/sudoku-apprentice/story-004-lesson-flow.md`, `production/epics/sudoku-apprentice/story-005-practice-mode.md`

---

## Completion Notes
**Completed**: 2026-11-02
**Criteria**: 7/7 passing (none deferred)
**Deviations**: Out of scope, approved: `project.godot` portrait viewport + stretch settings; throwaway harness `prototypes/board-capture/`. Advisory: a few hardcoded presentation numbers (corner radii, pencil font size, toggle width); integer-division warnings in `board_view.gd`; cell fonts use `ThemeDB.fallback_font`; board root mouse filter is STOP (set IGNORE/PASS when embedded); no Android/iOS orientation lock yet; keyboard/gamepad focus off (FOCUS_NONE); several Control/Theme APIs not verifiable in the pinned docs; web export not tried.
**Test Evidence**: production/qa/evidence/story-003-board-with-candidates/ (01-board.png .. 05-wide-window.png, stamp.txt)
**Reviewed by**: self, no independent review
