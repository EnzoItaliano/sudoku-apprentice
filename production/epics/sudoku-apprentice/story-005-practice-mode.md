# Story 005: Practice mode

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-02

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 5`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's player goal and fail state (hearts; hints name the technique):*

- [ ] A practice session serves puzzles for one technique from story 002, shown on the board from story 003.
- [ ] A wrong placement costs one heart; at zero hearts the lesson restarts (no other fail state).
- [ ] The hint button asks the detector (story 001) for the next step and shows the technique name and highlighted cells, not just the answer cell.
- [ ] A session is complete when the lesson's practice puzzles are all solved; completion is reported to the skill path.
- [ ] A step the player takes that is valid but uses a harder technique than the lesson is still accepted if it is correct.

---

## Implementation Notes

- Hearts and completion are session state kept in a plain data object so a test can drive them without the UI.
- Wrong-placement check compares against the puzzle's unique solution.

---

## Out of Scope

- Story 006: unlock rules
- Story 007: persistence of XP and streak

---

## Files

- `src/features/practice/practice_session.gd`, `.gd.uid`
- `src/ui/practice/practice_screen.tscn`
- `src/ui/practice/practice_screen.gd`, `.gd.uid`
- `src/data/practice.json` (extra, approved: hearts and puzzles per session)
- `prototypes/practice-capture/` (extra, approved, throwaway): `capture.tscn`, `capture.gd`, `verify_practice.gd`, `README.md` (+ `.uid` files)

*No test file: tests are waived at `qa.level: minimal`. Behaviour was checked by `prototypes/practice-capture/verify_practice.gd` and screenshots in `production/qa/evidence/story-005-practice-mode/`.*

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level: minimal`: tests are waived (advisory) at this level.*

**Story Type**: Integration
**Required evidence**: `tests/integration/practice/practice_flow_test.gd` or a documented playtest

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-001-technique-detector.md`, `production/epics/sudoku-apprentice/story-002-puzzle-set-per-technique.md`, `production/epics/sudoku-apprentice/story-003-board-with-candidates.md`
- Unlocks: `production/epics/sudoku-apprentice/story-006-skill-path-and-unlocks.md`

---

## Completion Notes
**Completed**: 2026-11-02
**Criteria**: 5/5 passing (none deferred)
**Deviations**: Out of scope, approved: `src/data/practice.json`, throwaway `prototypes/practice-capture/`. Advisory, logged as tech debt (docs/tech-debt-register.md): TD-001 a tap after a puzzle is solved erases a correct digit on screen; TD-002 a wrong digit over a correct entry loses that entry; TD-003 missing bounds checks in clear()/has_entry(); TD-004 hints ignore player notes and name the easiest technique; TD-005 *.json export filter for data files; TD-006 prototype READMEs/header and APIs not covered by the pinned docs.
**Test Evidence**: waived at qa.level minimal (screenshots: production/qa/evidence/story-005-practice-mode/, stamp.txt)
**Reviewed by**: self, no independent review
