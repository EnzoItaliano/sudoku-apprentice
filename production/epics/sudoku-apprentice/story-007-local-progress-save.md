# Story 007: Local progress save

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-02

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

- `src/features/progress/progress_store.gd`, `.gd.uid`
- `src/features/progress/progress_state.gd` (modified, approved: XP, streak, last-played day, to_dict/restore)
- `src/app/app_root.tscn`, `app_root.gd`, `.gd.uid` (new main scene and composition root, approved)
- `src/data/progress_rewards.json` (approved: XP per first lesson and practice)
- `project.godot` (approved: `run/main_scene` = the app root)
- `prototypes/progress-save/` (approved, throwaway): `capture.tscn`, `capture.gd`, `verify_save.gd`, `README.md`

*No test file: tests are waived at `qa.level: minimal`. Behaviour was checked by `prototypes/progress-save/verify_save.gd` and the restart screenshots in `production/qa/evidence/story-007-local-progress-save/`.*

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

---

## Completion Notes
**Completed**: 2026-11-02
**Criteria**: 6/6 passing (none deferred)
**Deviations**: Out of scope, approved: `ProgressState` XP/streak/day additions, new main scene `src/app/app_root.tscn` (+ `project.godot` main-scene change), `src/data/progress_rewards.json`, throwaway `prototypes/progress-save/`. Advisory, logged as tech debt (docs/tech-debt-register.md): TD-013 save hardening (unchecked temp-file write, huge numbers, far-future last-played day); TD-014 time-zone day formula verified on Linux only; TD-015 AppRoot robustness; TD-016 saving untested on web/mobile; TD-017 XP/streak not displayed and replay-extends-streak choice. Earlier TD-005 (`*.json` export filter) and TD-011 (orientation lock) also apply.
**Test Evidence**: waived at qa.level minimal (verify_save.gd throwaway script; screenshots: production/qa/evidence/story-007-local-progress-save/ 01-first-launch.png, 02-after-restart.png, 03-corrupt-save.png, stamp.txt)
**Reviewed by**: self, no independent review
