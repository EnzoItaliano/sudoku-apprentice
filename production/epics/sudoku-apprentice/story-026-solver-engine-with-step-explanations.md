# Story 026: Solver engine with step explanations

> **Epic**: sudoku-apprentice
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:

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

- `src/features/solver/solver.gd`, `src/features/solver/solver_session.gd`, `src/features/solver/step_explainer.gd` (new)
- `src/translations/pt_BR.po`
- `tests/unit/solver/solver_test.gd` (new)

---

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
