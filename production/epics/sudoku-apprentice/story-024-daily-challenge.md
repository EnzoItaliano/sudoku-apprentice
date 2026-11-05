# Story 024: Daily challenge

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 9 (daily challenge: one puzzle per day at the player's current level; solving it gives XP and counts toward the streak)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] `DailyChallenge` (pure logic, clock injected) picks the day's puzzle from the local day number and the player's level, where level is the hardest technique the player has unlocked; the same day and level always give the same puzzle, consecutive days differ, and a puzzle is not repeated until the pool for that technique is used up.
- [ ] A player who has only the first technique unlocked gets a puzzle that needs only that technique; with everything unlocked the puzzle needs the hardest unlocked technique.
- [ ] The progress save moves to version 2 with a `daily_completed_day` field; a version-1 file still loads (the field absent means not done), and a saved day in the future is treated as absent (same rule as `last_played_day`).
- [ ] Solving the day's puzzle awards `xp_per_daily` once (new key in `progress_rewards.json`, 0 when absent) and counts as a streak day by the same rule a lesson uses.
- [ ] Hearts work as in practice; running out of hearts restarts the same puzzle with no extra penalty.
- [ ] Playing again on the same day is allowed as practice but awards nothing and changes no streak (same replay rule as lessons).
- [ ] A challenge opened before midnight and solved after counts for the day it was opened; a clock that moves backwards changes nothing.
- [ ] The path screen shows a Daily challenge entry (touch target at least 48 px) in two states, available and done today, with the XP it gives; it works by touch, keyboard and gamepad.
- [ ] All new text goes through `tr()` and has `pt_BR` entries (the story 021 coverage test passes); retained screenshots of both entry states and of the challenge in play.

---

## Implementation Notes

- Reuse `PracticeSession` and `PracticeScreen` with a single-puzzle set instead of building a new play screen.
- Choose the puzzle with a stable hash of (day, level), never `randi()`, so it survives restarts and works offline.

---

## Out of Scope

- Packs: story 025
- Online leaderboards or sharing a daily result: not planned

---

## Files

- `src/features/daily/daily_challenge.gd` (new)
- `src/features/progress/progress_state.gd`, `src/features/progress/progress_store.gd` (save v2, `daily_completed_day`)
- `src/data/progress_rewards.json` (`xp_per_daily`: 15, placeholder)
- `src/ui/path/skill_path_screen.gd`, `src/ui/path/skill_path_screen.tscn` (Daily challenge entry)
- `src/ui/practice/practice_screen.gd` (`start_single`)
- `src/translations/pt_BR.po` (6 entries)
- `src/app/app_root.gd` (outside the original list: rewards loader reads `xp_per_daily`)
- `src/core/puzzle_library.gd` (outside the original list: `from_puzzles` for the one-puzzle session)
- `tests/integration/daily/daily_challenge_test.gd` (new)
- `tests/integration/progress/progress_store_test.gd` (outside the original list: save version 2)
- `tests/integration/path/skill_path_touch_test.gd` (outside the original list: touch tap on the Daily challenge entry)
- `production/qa/evidence/story-024-daily-challenge/` (6 screenshots, stamp)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory), but a UI surface's retained screenshot is not.*

**Story Type**: Integration
**Required evidence**: `tests/integration/daily/daily_challenge_test.gd`; retained screenshots in `production/qa/evidence/story-024-daily-challenge/`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-021-brazilian-portuguese-translation.md`, `production/epics/sudoku-apprentice/story-023-expanded-puzzle-pool.md`
- Unlocks: `production/epics/sudoku-apprentice/story-025-puzzle-packs.md`

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 9/9 passing (none deferred)
**Deviations**: `xp_per_daily` = 15 is a placeholder (the brief gives no value); `en.pot` lacks the 6 new strings (coverage test checks only `pt_BR.po`); a full daily solve was driven by tests, not played in the running app; files outside the original list: `src/app/app_root.gd` (rewards loader reads `xp_per_daily`), `src/core/puzzle_library.gd` (`from_puzzles`), `tests/integration/progress/progress_store_test.gd` (save version 2), `tests/integration/path/skill_path_touch_test.gd` (touch tap on the entry). The puzzle order for a level repeats every pool-size days (allowed by AC-1). Engine check (godot-gdscript-specialist) found no 4.7 API problems; its backwards-clock finding was fixed with a regression test seen failing first.
**Test Evidence**: `tests/integration/daily/daily_challenge_test.gd` (34 cases) and `tests/integration/path/skill_path_touch_test.gd::test_touch_tap_on_daily_entry_opens_the_daily_challenge` (windowed; seen failing with the button disconnected); full suite 324 cases, 0 failures, 6 skipped (headless touch tests, all pass windowed); screenshots `production/qa/evidence/story-024-daily-challenge/01-06*.png` with stamp
**Reviewed by**: self, no independent review
