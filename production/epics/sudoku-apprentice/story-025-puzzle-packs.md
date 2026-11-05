# Story 025: Puzzle packs

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:  2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 10 (puzzle packs: themed sets of puzzles, playable any time and unlocked by progress)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] `src/data/packs.json` defines 13 packs: one per technique (all of that technique's puzzles) and three level packs: Beginner (techniques 1-3), Intermediate (4-7) and Expert (8-10).
- [ ] A technique pack unlocks when that technique's lesson and practice are completed; a level pack unlocks when all its techniques are completed. Locked packs are visible, with the reason.
- [ ] A Packs screen, opened from the path screen, lists every pack with its locked or unlocked state and how many puzzles are solved out of the total; tapping a locked pack shows the message, like a locked technique does.
- [ ] Opening a pack plays its puzzles one at a time, unsolved first, with hints and hearts as in practice (reusing `PracticeSession`/`PracticeScreen`).
- [ ] A solved puzzle is remembered in the progress save (`packs_solved`, saved in the version-2 format from story 024); unknown puzzle ids in a save are dropped on load, and a version-1 file still loads.
- [ ] Finishing every puzzle of a pack shows a completion message; replaying a solved pack is allowed.
- [ ] Packs award no XP and never change the streak.
- [ ] Works by touch, keyboard and gamepad; all new text goes through `tr()` with `pt_BR` entries (the story 021 coverage test passes).
- [ ] Retained screenshots of the Packs screen (some locked, some unlocked), and a pack in play.

---

## Implementation Notes

- Level-pack puzzle lists are the union of their techniques' puzzles; no duplicated puzzle data.
- The 13-pack layout, "no XP" and the level groupings are decisions from story drafting and can be changed in this file before implementation.

---

## Out of Scope

- Downloadable or purchasable packs: out of scope in the brief
- Daily challenge: story 024

---

## Files

- `src/data/packs.json` (new: 13 packs, technique lists only)
- `src/features/packs/pack_library.gd` (new: `PackLibrary`)
- `src/features/progress/progress_state.gd`, `src/features/progress/progress_store.gd` (`packs_solved` in the v2 save)
- `src/ui/packs/packs_screen.gd`, `src/ui/packs/packs_screen.tscn` (new: `PacksScreen`)
- `src/ui/path/skill_path_screen.gd`, `src/ui/path/skill_path_screen.tscn` (Puzzle packs entry)
- `src/translations/pt_BR.po`, `src/translations/en.pot` (12 msgids)
- `src/app/app_root.gd` (outside the original list: passes the known puzzle ids to `load_progress`; errors when the puzzle library fails to load)
- `tests/integration/packs/puzzle_packs_test.gd` (new)
- `tests/integration/path/skill_path_touch_test.gd` (outside the original list: 2 touch tests for packs)
- `tests/unit/localization/translation_coverage_test.gd` (outside the original list: also checks pack names)
- `production/qa/evidence/story-025-puzzle-packs/` (8 screenshots, stamp)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory), but a UI surface's retained screenshot is not.*

**Story Type**: Integration
**Required evidence**: `tests/integration/packs/puzzle_packs_test.gd`; retained screenshots in `production/qa/evidence/story-025-puzzle-packs/`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-021-brazilian-portuguese-translation.md`, `production/epics/sudoku-apprentice/story-023-expanded-puzzle-pool.md`, `production/epics/sudoku-apprentice/story-024-daily-challenge.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 9/9 passing (AC-6's completion message is covered by tests only, not seen on screen)
**Deviations**: files outside the original list, accepted on close: `src/app/app_root.gd` (passes the known puzzle ids to `load_progress`; logs an error when the puzzle library fails to load), `tests/integration/path/skill_path_touch_test.gd` (2 pack touch tests), `tests/unit/localization/translation_coverage_test.gd` (also checks pack names). Advisory items logged as TD-029 to TD-032: draft pt_BR wording ("Avançado" for Expert; "Bloqueada" vs "Bloqueado"), the "Puzzle 1 of 1" label inside a pack, the completion message and the save round trip not seen in the running app, and `en.pot` lacking the story 024 strings. A save with no known puzzle-id set keeps every `packs_solved` id (found in review; regression test seen failing first). Engine check (godot-gdscript-specialist) found no 4.7 API problems.
**Test Evidence**: `tests/integration/packs/puzzle_packs_test.gd` (24 tests) and 2 windowed touch tests in `tests/integration/path/skill_path_touch_test.gd`; full suite 350 cases, 0 failures, 8 skipped (headless touch tests, all pass windowed); screenshots `production/qa/evidence/story-025-puzzle-packs/01-08*.png` with stamp
**Reviewed by**: self, no independent review
