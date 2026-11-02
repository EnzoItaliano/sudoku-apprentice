# Story 005: Practice mode

> **Epic**: sudoku-apprentice
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: [set by /dev-story when implementation begins]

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

- `src/features/practice/practice_session.gd`
- `src/ui/practice/practice_screen.tscn`
- `src/ui/practice/practice_screen.gd`
- `tests/integration/practice/practice_flow_test.gd`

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
