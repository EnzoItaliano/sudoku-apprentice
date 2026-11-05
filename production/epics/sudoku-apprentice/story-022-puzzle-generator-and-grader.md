# Story 022: Puzzle generator and grader (offline tool)

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP features 9 and 10 (enabling work: daily challenge and packs need far more than the 50 puzzles the app has)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] A tool script under `tools/puzzles/` runs headless (`godot --headless --path . -s ...`) with a technique id, a count, a seed and an output file.
- [ ] It builds a random complete valid grid from the seeded RNG and removes cells while the puzzle keeps exactly one solution; uniqueness is checked by a reusable `SolutionCounter` in `src/core/` that stops counting at 2.
- [ ] Grading uses the existing `TechniqueDetector`: a puzzle is accepted for technique T only when it can be solved with techniques up to T's level and cannot be solved with techniques below T's level (T is required).
- [ ] The same seed gives byte-identical output (tested).
- [ ] Puzzles already in the library (by givens) are never produced again, and new ids continue the numbering (`<technique>-021`, ...).
- [ ] Output uses the existing pool format (`id`, `givens`, `solution`, `technique`).
- [ ] An attempt limit stops a run that cannot find a puzzle, and reports how many were found per technique and how many attempts it took, instead of looping.
- [ ] A documented run finds at least 3 valid puzzles for each of the 10 techniques; if a rare technique (Swordfish, XY-Wing, simple coloring) cannot be reached by random removal, the Completion Notes say which and what was tried.
- [ ] Unit tests cover: `SolutionCounter` (0, 1 and more than 1 solutions), the grading rule on known puzzles, determinism, and duplicate rejection.

---

## Implementation Notes

- Slow search is fine: this runs offline, never in the shipped app.
- Rare techniques may need a smarter approach (start from a grid that contains the pattern) if random removal rarely produces them.

---

## Out of Scope

- Adding the generated puzzles to the shipped pool: story 023
- Generating puzzles inside the app at runtime

---

## Files

- `tools/puzzles/generate_puzzles.gd` (new)
- `src/core/solution_counter.gd` (new)
- `tests/unit/tools/puzzle_generator_test.gd` (new)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Logic
**Required evidence**: `tests/unit/tools/puzzle_generator_test.gd`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None
- Unlocks: `production/epics/sudoku-apprentice/story-023-expanded-puzzle-pool.md`, `production/epics/sudoku-apprentice/story-026-solver-engine-with-step-explanations.md`

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 9/9 passing
**Documented run** (seed 1, headless): 3 puzzles for each of the 10 techniques, written to the scratchpad dir `.../scratchpad/generated/` (not in the repo; story 023 adds them to the pool). Attempts: naked_single 3, hidden_single 3, naked_pair 14, hidden_pair 28, pointing_pair 31, naked_triple 292, x_wing 745 (limit 3000), xy_wing 11, swordfish 433 (limit 3000), simple_chains 46. No technique was out of reach and no pattern-seeded approach was needed. The timings are the programmer's console figures; only the X-Wing and Swordfish logs survive.
**Deviations**: each pool file has 5 puzzles, so new ids start at `-006`, not the story's `-021` (first number is a parameter); the tool preloads `solution_counter.gd` because the class cache was stale (TD-028); generator robustness gaps (TD-027)
**Test Evidence**: `tests/unit/tools/puzzle_generator_test.gd` (16 tests); full suite 268 cases, 0 failures
**Reviewed by**: self, no independent review
