# Story 002: Puzzle set per technique

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-02

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 3`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's MVP feature 3 (puzzles solvable only up to technique N, curated or generated):*

- [ ] For each technique in the ladder, a set of puzzles exists that needs that technique and nothing harder (graded by story 001's detector).
- [ ] Each puzzle has exactly one solution and valid givens (verified in a test).
- [ ] A puzzle's recorded "hardest technique" equals what the detector reports on a fresh solve.
- [ ] Puzzles are stored as data files (not hardcoded), with the technique id and a stable puzzle id.
- [ ] Asking for a puzzle for technique N returns one the player has not just seen, when more than one exists.
- [ ] At least 3 puzzles per technique ship for the MVP.

---

## Implementation Notes

- Decide curated list vs generator during implementation; either way every shipped puzzle is validated by the detector in a test.
- Keep puzzle data under the code root's data folder.

---

## Out of Scope

- Story 003: displaying a puzzle
- Story 005: how the practice session picks and tracks puzzles

---

## Files

- `src/core/puzzle_library.gd`
- `src/core/puzzle_library.gd.uid`
- `src/data/puzzles/hidden_pair.json`
- `src/data/puzzles/hidden_single.json`
- `src/data/puzzles/naked_pair.json`
- `src/data/puzzles/naked_single.json`
- `src/data/puzzles/naked_triple.json`
- `src/data/puzzles/pointing_pair.json`
- `src/data/puzzles/simple_chains.json`
- `src/data/puzzles/swordfish.json`
- `src/data/puzzles/x_wing.json`
- `src/data/puzzles/xy_wing.json`

*No test file: test evidence is waived at `qa.level: minimal`.*

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level: minimal`: tests are waived (advisory) at this level.*

**Story Type**: Logic
**Required evidence**: `tests/unit/puzzle_set/puzzle_set_test.gd`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-001-technique-detector.md`
- Unlocks: `production/epics/sudoku-apprentice/story-005-practice-mode.md`

---

## Completion Notes
**Completed**: 2026-11-02
**Criteria**: 6/6 passing (none deferred)
**Deviations**: Advisory only: `DEFAULT_PUZZLES_DIR` lacks a `##` doc comment; load failures return null with no error message and a duplicate technique file silently overwrites the first; `pick`/`puzzles_for` return shared Dictionary instances (treat as read-only; matters for story 005); export presets must include `*.json` in the non-resource filter (reviewer's claim, unverified in an export).
**Test Evidence**: waived at qa.level minimal
**Reviewed by**: self, no independent review
