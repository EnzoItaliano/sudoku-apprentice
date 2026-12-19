# Story 048: Daily drill challenge

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic + UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-19

## Context

**GDD**: `design/game-brief.md`
**Requirement**: user request 2026-12-19: "Besides the daily puzzle I want to have a daily drill challenge only with the intermediate to advanced techniques".

Decisions (user, 2026-12-19): techniques of levels 5-10; open to everyone, not gated by unlocks; one hard drill a day; a second card on the Daily tab; XP once a day and no streak.

**ADR Governing Implementation**: N/A (minimal — no ADRs)

## Acceptance Criteria

- [x] The Daily tab has two cards: the daily puzzle and the daily drill, each with its status and a Start / Play again button.
- [x] The daily drill is one drill (`DrillScreen.start_single`), of a technique with level >= `daily_drill_min_level` (5, in `practice.json`).
- [x] The same day always gives the same drill, with no random seed; consecutive days use different techniques; a technique's drill does not repeat until its pool is used up.
- [x] The daily drills are their own set (`src/data/daily_drills/`, 387 drills from 340 new puzzles, enough for a year without a repeat), never a lesson drill or made from a lesson puzzle; a test checks it.
- [x] Not gated by unlocks: a player with no lesson done can play it.
- [x] The first finish of a day gives `xp_per_daily_drill` (10, in `progress_rewards.json`); a replay gives nothing; the streak is untouched.
- [x] A drill opened before midnight and finished after counts for the day it was opened.
- [x] `daily_drill_completed_day` is saved and loaded; an older save without it loads as not done.
- [x] Back leaves without a reward. Out of hearts restarts the same drill.
- [x] New texts are translatable (`en`, `pt_BR`).

## Out of Scope

- Streak or badges for the drill; more than one drill a day; picking the technique.

## Files

- `src/features/daily/daily_drill.gd` — new `DailyDrill`
- `src/features/progress/progress_state.gd`, `progress_store.gd` — `daily_drill_completed_day`, `mark_daily_drill_completed`
- `src/ui/practice/drill_screen.gd` — `start_single`
- `src/ui/navigation/flow_host.gd`, `main_navigator.gd` — `open_daily_drill`
- `src/ui/daily/daily_screen.gd`, `daily_screen.tscn` — second card
- `src/ui/navigation/line_icon.gd` — `TARGET` icon
- `src/data/practice.json`, `progress_rewards.json`, `src/app/app_root.gd`, translations
- `src/data/daily_drills/` — drills, source puzzles, README
- `tests/integration/daily/daily_drill_test.gd` — 15 tests

## Test Evidence

`production/qa/evidence/story-048-daily-drill/` (Daily tab, daily drill). Real-phone check not done yet.
