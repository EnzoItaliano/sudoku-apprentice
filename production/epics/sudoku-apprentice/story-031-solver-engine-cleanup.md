# Story 031: Solver engine cleanup

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-06

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 11`; tech debt TD-035, TD-036, TD-037

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] `SolverSession` keeps its own copy of the result and steps: `show_rest()` no longer changes the caller's Dictionary, and `step()` no longer returns the live step (TD-035).
- [ ] `position` can't be set out of range from outside the session (TD-035).
- [ ] The `as Array[Dictionary]` cast that gives null for an untyped array is gone, and the tests that lock in sharing (`is_same`) compare content instead (TD-035).
- [ ] `Solver.fill_rest` time is measured on hard puzzles on a real Android phone. If "Show the rest" visibly stalls, it is sped up; otherwise the number is recorded and TD-036 is closed (TD-036). **Decision, user, 2026-11-06: no speed-up.** Worst case 229 ms on the phone, once per press, not counted as a visible stall. Timing in `production/qa/evidence/story-031-solver-engine-cleanup/fill-rest-timing.md`.
- [ ] At least one more stuck puzzle shows steps kept before the techniques run out, and a test checks the "reason" wording of an explanation (TD-037).
- [ ] The test file follows the `[system]_[feature]_test.gd` naming, and the `-1` unit fallbacks in `step_explainer.gd` can't print "row 0" (TD-037).

---

## Implementation Notes

- Speed-up options if needed: keep the final board in the result and try only each cell's candidate digits, or add a `SolutionCounter` function that returns the solved grid.
- The existing figures of 30–150 ms were measured by an agent, and never on a device.
- Inkala 2012 and Easter Monster give zero steps, so a different stuck puzzle is needed.

---

## Out of Scope

- The solver screen: story 032
- New techniques

---

## Files

- `src/features/solver/solver_session.gd`
- `src/features/solver/step_explainer.gd`
- `tests/unit/solver/solver_engine_test.gd` (renamed from `solver_test.gd`)
- `tests/integration/solver/solver_screen_test.gd` (comment only)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Logic
**Required evidence**: existing and updated tests under `tests/unit/solver/`, plus the phone timing

**Status**: [x] Created: `tests/unit/solver/solver_engine_test.gd` (25 solver tests) and the phone timing in `production/qa/evidence/story-031-solver-engine-cleanup/`

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-026-solver-engine-with-step-explanations.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-06
**Criteria**: 6/6 passing (`fill_rest` needed no speed-up: worst case 229 ms on the phone, user's decision)
**Deviations**: Advisory: a step with no findable unit now gets a blank reason on screen, not run on a phone; `unit_name(-1)` called directly can still return "row 0"; phone timing covers four puzzles on one phone and was not judged by eye; the 9 skipped tests in the full suite were not looked at. Out of scope: a comment in `tests/integration/solver/solver_screen_test.gd`, and the register (TD-035 to TD-037 closed).
**Test Evidence**: waived at `qa.level: minimal`; solver tests and `fill-rest-timing.md` in `production/qa/evidence/story-031-solver-engine-cleanup/`
**Reviewed by**: self, no independent review
