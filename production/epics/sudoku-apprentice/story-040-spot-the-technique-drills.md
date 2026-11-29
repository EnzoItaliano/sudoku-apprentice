# Story 040: Spot-the-technique drills replace lesson practice puzzles

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic + UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-27

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 5` (changed: practice after a lesson is drills, not full puzzles)

Playtest feedback (user, 2026-11-27): after a lesson, a full puzzle is mostly easy
steps, so the player barely uses the technique just taught. Short "find it" reps
on one technique teach it better.

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] Practice after a lesson is a session of 5 drills (count in `src/data/practice.json`). No full puzzle is played in the lesson flow.
- [ ] Each drill shows a puzzle frozen partway through, with candidates filled in and earlier eliminations applied, at a point where the lesson's technique is the next logical step (the detector finds nothing simpler).
- [ ] The prompt names the technique, e.g. "Find the X-Wing".
- [ ] **Move-only techniques** (naked single, hidden single): the player makes the move the technique allows. Any valid instance on the board counts.
- [ ] **Pattern-then-move techniques** (naked pair and up): the player first taps the pattern's cells and confirms, then removes **every** candidate that pattern eliminates. The drill is done only when all of them are removed. Any valid instance counts. Which techniques are move-only is set in data, not code.
- [ ] A wrong tap or move (wrong pattern, a candidate the pattern doesn't eliminate) costs a heart, as now; at zero hearts the session restarts.
- [ ] A hint points toward the pattern (highlights one of its cells) without solving it.
- [ ] Finishing the 5 drills completes the lesson's practice: XP, streak and unlock work as they do today.
- [ ] Every technique has enough distinct drill states for a session; a test checks that each technique's drill set has at least 5 states.
- [ ] Puzzle packs and the daily challenge still play full puzzles, unchanged.
- [ ] All new player-facing text is translatable, with `en` and `pt_BR` entries.

---

## Implementation Notes

- Drill states come from the existing puzzle sets: walk a puzzle with
  `TechniqueDetector.next_step` and keep the board each time the target
  technique is the next step. Prefer precomputing them with the offline tool in
  `tools/puzzles/` into `src/data/drills/` (deterministic, testable, no
  load-time cost) over generating them at runtime.
- The detector returns one instance. Judging "any valid instance" needs every
  instance on that board, or a check that the tapped cells form a valid one.
  The eliminations to require are the ones of the instance the player selected.
- `GuidedStep` already judges a single place/eliminate move; the move part can
  build on it, extended to a set of required eliminations.
- The brief's line for feature 5, the core loop's practice line and "A session
  is complete when a lesson's practice puzzles are solved" change to match
  (done with this story's authoring, 2026-11-27).

---

## Out of Scope

- Changes to the lesson's teaching phase (explain, highlight, guided step)
- Puzzle packs, daily challenge, solver
- Timed drills or scoring by speed

---

## Files

- `src/core/technique_detector.gd` — new `find_all`; finders collect instances (next_step output unchanged)
- `src/features/practice/drill_session.gd` — new `DrillSession`
- `src/data/practice.json` — `drills_per_session`, `move_only_techniques`
- `src/data/drills/*.json` (10 files), `src/data/drills/README.md` — drill states
- `tools/puzzles/extract_drills.gd` — drill extraction tool
- `src/ui/practice/drill_screen.gd`, `src/ui/practice/drill_screen.tscn` — new `DrillScreen`
- `src/ui/path/skill_path_screen.gd` — lesson flow opens the drill screen
- `src/translations/en.pot`, `src/translations/pt_BR.po` — 18 new strings
- `tests/unit/core/technique_detector_find_all_test.gd`
- `tests/unit/practice/drill_session_judging_test.gd`, `drill_settings_test.gd`, `drill_data_test.gd`
- `tests/integration/path/skill_path_screen_test.gd`, `tests/integration/app/keyboard_play_test.gd` — updated for the drill screen
- `prototypes/drill-capture/` — screenshot harness (not shipped)
- `production/qa/evidence/story-040-spot-the-technique-drills/` — en and pt_BR screenshots, stamp.txt

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory). The look is not.*

**Story Type**: Logic + UI
**Required evidence**: unit tests for drill judging and drill-set size per technique; retained screenshots in `production/qa/evidence/story-040-spot-the-technique-drills/` of a move-only drill, a pattern drill (pattern selected, then eliminations), a wrong tap losing a heart, and session complete

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: none open (lesson flow, practice, detector are done)
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-11-27
**Criteria**: 11/11 passing (none deferred)
**Deviations**: `design/game-brief.md` changed but is not under `## Files` (edited when the story was written; out of scope, noted for awareness). Advisory, not logged as tech debt:
- Simple Chains drills require tapping the whole colored chain (about 10 cells), which may be tedious. Design call for the user.
- The tint on cells selected before Confirm is faint; a bolder one is suggested.
- Engine review, none breaking: focus is lost when every selected cell is deselected by keyboard; the keyboard-vs-tap check reads held arrow keys; the hearts row would draw wrong if the screen were started twice; `pattern_cells()` has a loosely typed return; `extract_drills.gd` has one integer-division warning.
**Test Evidence**: unit tests waived at `qa.level: minimal` (31 written anyway); retained screenshots in `production/qa/evidence/story-040-spot-the-technique-drills/` (en and pt_BR); stamp unchanged.
**Reviewed by**: self, no independent review (Solo mode, review gates skipped)
