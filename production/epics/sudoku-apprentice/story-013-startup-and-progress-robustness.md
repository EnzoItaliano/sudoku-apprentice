# Story 013: Startup and progress robustness

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 7 (follow-up to stories 006, 007, 010, 011: TD-015, TD-017, TD-020 in docs/tech-debt-register.md)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] AppRoot checks that the path screen scene loaded; on failure it logs a clear error and shows a message instead of crashing on a null cast.
- [ ] AppRoot shows a visible error message (not a blank screen) when the technique list fails to load.
- [ ] AppRoot reads the rewards file with `JSON.new().parse` (like the store), so a bad file gives a handled error and defaults, with no engine error spam.
- [ ] The replay rule is decided: either a replayed lesson on a new day extends the streak and earns no XP (documented as intended), or it does neither. The choice is recorded in the Completion Notes and `ProgressState` follows it.
- [ ] A disabled Finish button in the lesson screen (and the practice equivalent) shows no keyboard focus ring; it is not focusable while disabled and regains focus behaviour when enabled.
- [ ] A retained screenshot of the lesson screen with Finish disabled shows no ring.
- [ ] TD-015, TD-017 and TD-020 are marked Resolved in `docs/tech-debt-register.md`.

---

## Implementation Notes

- Replay rule: see the story 010 Completion Notes for the current behaviour before changing it.
- Set `focus_mode = FOCUS_NONE` while disabled and restore it on enable, or style the disabled state without a ring.

---

## Out of Scope

- Gamepad navigation: story 015
- Android/web lifecycle notifications: story 018

---

## Files

- `src/app/app_root.gd` — load-failure messages, rewards via JSON.new().parse
- `src/features/progress/progress_state.gd` — replay rule documented (comment only)
- `src/ui/lesson/lesson_screen.gd` — no focus while Finish is disabled
- `src/ui/practice/practice_screen.gd` — no focus while Hint is disabled
- `tests/integration/app/app_root_test.gd` — 4 test functions (new)
- `production/qa/evidence/story-013-startup-and-progress-robustness/01-lesson-finish-disabled.png`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory), but a retained screenshot is not.*

**Story Type**: Integration
**Required evidence**: `tests/integration/` test for the load failures and replay rule; retained screenshot in `production/qa/evidence/story-013-startup-and-progress-robustness/`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-012-export-and-save-hardening.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 7/7 passing (none deferred)
**Replay rule (kept as is)**: a replayed lesson on a new day extends the streak and earns no XP; XP is only for the first completion. Change it in `ProgressState` if the rule should differ.
**Deviations**: None in scope. Out of scope but intended: `docs/tech-debt-register.md` (TD-015, TD-017, TD-020 Resolved) and `EPIC.md`. The practice Hint button got the same focus fix as Finish but was not captured on screen.
**Test Evidence**: `tests/integration/app/app_root_test.gd` (4 tests, full suite 216/216 passing); screenshot in `production/qa/evidence/story-013-startup-and-progress-robustness/`
**Reviewed by**: self, no independent review
