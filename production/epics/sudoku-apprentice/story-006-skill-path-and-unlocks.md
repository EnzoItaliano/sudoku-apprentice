# Story 006: Skill path and unlocks

> **Epic**: sudoku-apprentice
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: [set by /dev-story when implementation begins]

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 6`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's core loop (pick the next lesson, next technique unlocks):*

- [ ] The path screen shows about 10 techniques in basic-to-advanced order, each as locked, available, or completed.
- [ ] Only the first technique is available on a fresh start.
- [ ] Completing a technique's lesson and practice unlocks the next one.
- [ ] Tapping an available technique opens its lesson, then its practice (stories 004, 005); tapping a locked one does nothing but show it is locked.
- [ ] The path order and unlock rule come from the technique data file (story 001), not hardcoded.
- [ ] The path screen is the app's start screen and works at phone width.

---

## Implementation Notes

- Unlock state is held in a plain progress object that story 007 later saves and loads.

---

## Out of Scope

- Story 007: saving progress between sessions
- XP and streak display details

---

## Files

- `src/ui/path/skill_path_screen.tscn`
- `src/ui/path/skill_path_screen.gd`
- `src/features/progress/progress_state.gd`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level: minimal`: tests are waived (advisory), but a UI story's retained screenshot is not.*

**Story Type**: UI
**Required evidence**: a retained screenshot of the path with locked, available and completed nodes in `production/qa/evidence/`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-004-lesson-flow.md`, `production/epics/sudoku-apprentice/story-005-practice-mode.md`
- Unlocks: `production/epics/sudoku-apprentice/story-007-local-progress-save.md`
