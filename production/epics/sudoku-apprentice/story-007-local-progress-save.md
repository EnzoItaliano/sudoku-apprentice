# Story 007: Local progress save

> **Epic**: sudoku-apprentice
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: [set by /dev-story when implementation begins]

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 7`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's core loop (XP and streak) and MVP feature 7:*

- [ ] XP, current streak, last-played day, and the completed lessons are saved on device and restored on the next launch.
- [ ] A save/load round-trip returns an identical progress state (tested).
- [ ] The streak increases on the first completed lesson of a new day, resets after a missed day, and is unchanged by a second lesson the same day.
- [ ] A missing or corrupt save file starts a fresh progress state without crashing.
- [ ] Saving works on the web and mobile targets (uses the engine's user storage path, not a hardcoded desktop path).
- [ ] No account, cloud or network use.

---

## Implementation Notes

- Day boundaries use an injected clock so the streak rule is testable with no real time.
- Save format is versioned (a version field) so it can change later.

---

## Out of Scope

- Cloud sync, accounts, leaderboards

---

## Files

- `src/features/progress/progress_store.gd`
- `tests/integration/progress_save/progress_save_test.gd`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level: minimal`: tests are waived (advisory) at this level.*

**Story Type**: Integration
**Required evidence**: `tests/integration/progress_save/progress_save_test.gd` or a documented playtest

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-006-skill-path-and-unlocks.md`
- Unlocks: None
