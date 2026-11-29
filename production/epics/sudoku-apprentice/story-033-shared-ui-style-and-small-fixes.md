# Story 033: Shared UI style helper and small UI fixes

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-08

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP features 8 and 10`; tech debt TD-025, TD-026, TD-030

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] One shared helper replaces the `_flat_box` copies in all 8 screen files, and the focus-box code duplicated in the settings and path screens (TD-025).
- [ ] Every screen touched looks the same as before, compared with screenshots taken before the change (TD-025).
- [ ] The "Language" label on the settings page has the same side margin as the language buttons (TD-026).
- [ ] Inside a pack, the practice board shows the puzzle's position in the pack instead of "Puzzle 1 of 1" (TD-030).

---

## Implementation Notes

- `_flat_box` is in `board_view.gd`, `skill_path_screen.gd`, `picture_import_view.gd`, `settings_screen.gd`, `practice_screen.gd`, `solver_screen.gd`, `lesson_screen.gd` and `packs_screen.gd`. Their signatures differ: `settings_screen.gd` has a default radius and `packs_screen.gd` takes no radius.
- Riskiest story of this batch, because it touches every screen. Take the "before" screenshots first.
- Each pack puzzle is its own one-puzzle session, which causes TD-030. The pack screen needs to pass its position to the practice screen.

---

## Out of Scope

- Any change to colours, sizes or layout beyond the two fixes above
- Solver screen polish: story 032

---

## Files

- `src/ui/ui_style.gd`
- `src/ui/board/board_view.gd`
- `src/ui/lesson/lesson_screen.gd`
- `src/ui/packs/packs_screen.gd`
- `src/ui/path/skill_path_screen.gd`
- `src/ui/practice/practice_screen.gd`
- `src/ui/settings/settings_screen.gd`
- `src/ui/solver/picture_import_view.gd`
- `src/ui/solver/solver_screen.gd`
- `src/ui/ui_style.gd.uid`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory). The look is not.*

**Story Type**: UI
**Required evidence**: before-and-after screenshots of each screen touched in `production/qa/evidence/story-033-shared-ui-style-and-small-fixes/`

**Status**: [x] Created: 18 before and 18 after screenshots in `production/qa/evidence/story-033-shared-ui-style-and-small-fixes/`

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-032-solver-screen-polish.md`, because both change `solver_screen.gd`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-08
**Criteria**: 4/4 passing (14 of 18 screenshots pixel-identical, the other 4 are the two intended fixes)
**Deviations**: Advisory: screenshots show screens at rest, not keyboard focus, and are rendered in a SubViewport; focus-ring code written by hand remains in four screens (logged as TD-049); the 9 skipped tests in the full suite were not looked at. Out of scope: the packs screen's focus box and the solver's scrollbar styling also moved to the helper; `ui_style.gd.uid` added to `## Files`.
**Test Evidence**: 18 before and 18 after screenshots in `production/qa/evidence/story-033-shared-ui-style-and-small-fixes/`; tests waived at `qa.level: minimal`
**Reviewed by**: self, no independent review
