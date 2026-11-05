# Story 025: Puzzle packs

> **Epic**: sudoku-apprentice
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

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

- `src/data/packs.json` (new)
- `src/features/packs/pack_library.gd` (new)
- `src/features/progress/progress_state.gd`, `src/features/progress/progress_store.gd`
- `src/ui/packs/packs_screen.gd`, `src/ui/packs/packs_screen.tscn` (new)
- `src/ui/path/skill_path_screen.gd`, `src/ui/path/skill_path_screen.tscn`
- `src/translations/pt_BR.po`
- `tests/integration/packs/puzzle_packs_test.gd` (new)

---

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
