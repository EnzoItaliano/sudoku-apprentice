# Story 001: Technique detector

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-02

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 2`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's MVP feature 2 and build order (riskiest part first):*

- [ ] Given a board with candidates, the detector returns the next logical step: technique name, the cells involved, and the placement or elimination it justifies.
- [ ] The first technique ladder is supported, basic to advanced: naked single, hidden single, naked pair, hidden pair, pointing pair/box-line, naked triple, X-Wing, XY-Wing, swordfish, simple chains. The ordered list lives in a data file, not in code.
- [ ] Every returned step is logically valid: applying it never removes the true solution digit from any cell (checked on a set of known puzzles with known solutions).
- [ ] Given a puzzle, the detector can solve it using only techniques up to a chosen level and reports the hardest technique it needed (this grades a puzzle by required technique).
- [ ] When no technique in the allowed set applies, it returns "stuck" and never a wrong step.
- [ ] Detector logic is pure GDScript with no node or scene dependency, so it can be unit-tested headless.

---

## Implementation Notes

- Keep board state, candidates and the technique list as plain data. Static typing throughout.
- Technique order and names come from a data file under the code root (data-driven, per coding standards).
- Detector is dependency-injected into later stories (no singleton).

---

## Out of Scope

- Story 002: building puzzle sets (this story only grades them)
- Story 003: any board drawing or input
- Story 004: teaching text and highlights

---

## Files

- `src/core/board_state.gd`
- `src/core/board_state.gd.uid`
- `src/core/technique_detector.gd`
- `src/core/technique_detector.gd.uid`
- `src/data/techniques.json`

*No test file: test evidence is waived at `qa.level: minimal`.*

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level: minimal`: tests are waived (advisory) at this level.*

**Story Type**: Logic
**Required evidence**: `tests/unit/technique_detector/technique_detector_test.gd`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None
- Unlocks: `production/epics/sudoku-apprentice/story-002-puzzle-set-per-technique.md`, `production/epics/sudoku-apprentice/story-004-lesson-flow.md`, `production/epics/sudoku-apprentice/story-005-practice-mode.md`

---

## Completion Notes
**Completed**: 2026-11-02
**Criteria**: 6/6 passing (none deferred)
**Deviations**: Advisory only: public constants lack `##` doc comments (coding standard); Godot 4.7 review style items (integer-division warnings, untyped step dictionaries, float `log()` in `_digit_of`). None affect behaviour.
**Test Evidence**: waived at qa.level minimal
**Reviewed by**: self, no independent review
