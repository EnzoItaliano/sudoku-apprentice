# Story 026: Solver engine with step explanations

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 11 (offline solver: the solution step by step, with an explanation for each step)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] `Solver` validates a puzzle before solving: conflicting givens (reporting which cells conflict), no solution, and more than one solution each give a distinct result and no steps; a valid puzzle has exactly one solution (counted with `SolutionCounter` from story 022).
- [ ] For a valid puzzle it returns an ordered list of steps using the existing `TechniqueDetector`; each step has the technique id and name, the pattern cells, the placements and the eliminations, and an explanation.
- [ ] Each explanation is built from a template per technique and step type that names the cells (row and column), the digits and the reason, through `tr()` with placeholders; every template exists in English and `pt_BR` (the story 021 coverage test passes).
- [ ] The steps are correct: over every puzzle in the pool, every placement equals the known solution digit and no elimination removes a solution digit.
- [ ] When the techniques run out on a valid puzzle, the result is marked stuck, keeps the steps found so far, and can fill in the rest by search, with those cells marked "found by trial, no explanation".
- [ ] A puzzle that the techniques solve completely ends with a full grid that matches the unique solution.
- [ ] A `SolverSession` lets the caller move forward and back through the steps and read the board state at any step (steps are computed once).
- [ ] Unit tests cover: the three invalid cases, step correctness on pool puzzles, a stuck puzzle (a valid puzzle that needs a technique the app lacks), and forward/back navigation.

---

## Implementation Notes

- Initial candidates come from the givens, as in lessons; the solver never asks the player for candidates.
- Always prefer the easiest applicable technique (the detector's order), so explanations stay as simple as possible.
- Find a stuck test puzzle from a known hard-puzzle source or build one by hand; record where it came from.

---

## Out of Scope

- The screen: story 027
- Reading a puzzle from a picture: story 028

---

## Files

- `src/features/solver/solver.gd` (new: `Solver`, validation, technique steps, `fill_rest`)
- `src/features/solver/solver_session.gd` (new: `SolverSession`, navigation, board at any step, `show_rest`)
- `src/features/solver/step_explainer.gd` (new: `StepExplainer`, explanation templates)
- `src/translations/pt_BR.po` (16 entries)
- `src/translations/en.pot` (outside the original list: the same 16 msgids)
- `tests/unit/solver/solver_test.gd` (new: 15 tests)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Logic
**Required evidence**: `tests/unit/solver/solver_test.gd`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-021-brazilian-portuguese-translation.md`, `production/epics/sudoku-apprentice/story-022-puzzle-generator-and-grader.md`
- Unlocks: `production/epics/sudoku-apprentice/story-027-solver-screen.md`

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 8/8 passing (none deferred)
**Deviations**: `src/translations/en.pot` (outside the original list) holds the same 16 new msgids. Stuck behaviour as the user confirmed it: the result is marked stuck, keeps the steps found, and the rest is filled only on request (`Solver.fill_rest`, `SolverSession.show_rest`), marked "Found by trial, no explanation." Result shape: a Dictionary with `status` (SOLVED, STUCK, MALFORMED, CONFLICT, NO_SOLUTION, MULTIPLE_SOLUTIONS), `givens`, `conflicts`, `steps`, `grid`; MALFORMED is a fourth invalid status for bad input. Cells are named "R3C5" ("L3C5" in pt_BR). Stuck test puzzle: AI Escargot (Arto Inkala, 2006), source noted in the test. Advisory items logged as TD-033 to TD-037: draft pt_BR wording, explanations translated at solve time, `show_rest()` changing the caller's result, fill-by-search speed not measured independently, and test gaps (one stuck puzzle, file name, no check of the reason wording). Engine check (godot-gdscript-specialist) found no 4.7 API problems and no placeholder mismatches in pt_BR.
**Test Evidence**: `tests/unit/solver/solver_test.gd` (15 tests; the pool sweep was seen failing with a corrupted stored solution); full suite 365 cases, 0 failures, 8 skipped (headless touch tests). Run result: N/A, engine only, no screen until story 027.
**Reviewed by**: self, no independent review
