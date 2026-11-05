# Story 010: Show XP and streak

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 7 (follow-up to story 007: TD-017 in docs/tech-debt-register.md)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's core loop ("earn XP and keep the streak") and story 007, which saves both but shows neither:*

- [ ] The path screen shows the player's XP and current streak in a clear area at the top.
- [ ] The streak shown is `current_streak(today)`: after a missed day it reads 0 (checked with a fake clock).
- [ ] After completing a lesson or practice in the flow and returning to the path, XP and streak are updated without restarting (first lesson +10 XP, first practice +20 XP with the current rewards file).
- [ ] After an app restart, the saved XP and streak are shown.
- [ ] The replay rule stays as it is: a replayed lesson on a new day extends the streak and earns no XP. This is written in the Completion Notes so it can be changed later.
- [ ] In testing mode (`--unlock-all`) the values are shown but nothing is saved.
- [ ] The text is readable at 540x960 and nothing is clipped; node tap targets stay at least 48 px; text goes through `tr()`.
- [ ] Retained screenshots show the path with XP and streak before and after a completion.

---

## Implementation Notes

- Read the values from the progress object the screen already holds (`progress.xp`, `progress.current_streak()`); do not add a second source.
- Update on the existing `progress_changed` signal.

---

## Out of Scope

- Changing the streak or XP rules
- Animations or level/badge systems

---

## Files

- `src/ui/path/skill_path_screen.gd`
- `src/ui/path/skill_path_screen.tscn`
- `prototypes/path-capture/verify_progress_ui.gd` (new, throwaway)
- `prototypes/path-capture/capture.gd` (rewards for the `unlocked` state)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory, never "must exist and pass"), but a UI story's retained screenshot is not.*

**Story Type**: UI
**Required evidence**: retained screenshots in `production/qa/evidence/story-010-show-xp-and-streak/` of the path with XP and streak, before and after a completion

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-009-path-touch-and-polish.md`
- Unlocks: `production/epics/sudoku-apprentice/story-011-keyboard-control.md`

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 8/8 passing (AC-2, AC-4 and AC-6 confirmed by the user, not observed by the reviewer)
**Replay rule (kept as is)**: a replayed lesson on a new day extends the streak and earns no XP. XP is awarded only on the first completion of a lesson or practice. Change it in `ProgressState` if the rule should differ.
**Deviations**: Out of scope: `prototypes/path-capture/verify_progress_ui.gd` (new) and `capture.gd` (rewards for the `unlocked` state).
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-010-show-xp-and-streak/`
**Reviewed by**: self, no independent review
