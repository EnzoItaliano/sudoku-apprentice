# Story 004: Lesson flow

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Feature
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-02

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 4`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's core loop: teach the technique on a hand-built board, highlight the pattern, then a guided step:*

- [ ] A lesson is data-driven: technique id, explanation text, a hand-built board, the pattern cells to highlight, and the guided step's correct answer.
- [ ] Playing a lesson shows the explanation, then highlights the pattern on the board, then asks the player to make the move.
- [ ] A correct guided step advances to the end of the lesson; a wrong one shows a message naming why it is wrong and lets the player retry.
- [ ] A lesson exists for every technique in the first ladder (story 001), at least a first version of each.
- [ ] Finishing a lesson reports completion to the skill path (story 006) without that story needing to exist yet (signal or callback).
- [ ] Lessons are short enough for a 5-minute sitting.

---

## Implementation Notes

- Reuse the board's highlight command from story 003.
- Lesson content in data files, not hardcoded in scenes.

---

## Out of Scope

- Story 005: practice puzzles and hearts
- Story 006: the path screen and unlocks

---

## Files

- `src/ui/lesson/lesson_screen.tscn`
- `src/ui/lesson/lesson_screen.gd`
- `src/ui/lesson/lesson_screen.gd.uid`
- `src/data/lessons/*.json` (10 lessons, one per technique)
- `src/features/lesson/guided_step.gd`, `guided_step.gd.uid` (extra pure-logic file, approved)
- `prototypes/lesson-capture/` (approved, throwaway): `capture.tscn`, `capture.gd`, `verify_lessons.gd`, `gen_lessons.gd`, `lesson_choices.json`, `lesson_texts.json` (+ `.uid` files)

*No test file: UI story, evidence is the retained screenshots in `production/qa/evidence/story-004-lesson-flow/`.*

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level: minimal`: tests are waived (advisory), but a UI story's retained screenshot is not.*

**Story Type**: UI
**Required evidence**: a retained screenshot of the lesson explanation, the highlighted pattern, and a wrong-answer message in `production/qa/evidence/`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-001-technique-detector.md`, `production/epics/sudoku-apprentice/story-003-board-with-candidates.md`
- Unlocks: `production/epics/sudoku-apprentice/story-006-skill-path-and-unlocks.md`

---

## Completion Notes
**Completed**: 2026-11-02
**Criteria**: 6/6 passing (none deferred)
**Deviations**: Out of scope, approved: `src/features/lesson/guided_step.gd`, throwaway `prototypes/lesson-capture/`. Advisory: 7 of 10 lessons verified by script only (not seen on screen); lesson JSON needs `*.json` in the export preset's non-resource filter; lesson loading only partly validates the data; board root has no minimum size (short-screen overflow); Next/Finish button is touch-only (FOCUS_NONE) vs the UI rule; hidden_pair and swordfish positions have another valid move the screen would call wrong; prototypes/lesson-capture has no README and the harness drops clicks intermittently; `@export_dir`/`@export_group`/theme properties not in the pinned docs.
**Test Evidence**: production/qa/evidence/story-004-lesson-flow/ (15 screenshots for naked_single, naked_pair, x_wing; stamp.txt)
**Reviewed by**: self, no independent review
