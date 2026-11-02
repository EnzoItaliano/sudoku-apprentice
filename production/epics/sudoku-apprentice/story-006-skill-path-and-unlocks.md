# Story 006: Skill path and unlocks

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-02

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

- `src/features/progress/progress_state.gd`, `.gd.uid`
- `src/ui/path/skill_path_screen.tscn`
- `src/ui/path/skill_path_screen.gd`, `.gd.uid`
- `project.godot` (out of scope, approved: `run/main_scene` = the path screen)
- `prototypes/path-capture/` (approved, throwaway): `capture.tscn`, `capture.gd`, `verify_progress.gd`, `README.md` (+ `.uid` files)

*No test file: UI story, evidence is the retained screenshots in `production/qa/evidence/story-006-skill-path-and-unlocks/`. The Back button header is part of the path screen (approved extra).*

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

---

## Completion Notes
**Completed**: 2026-11-02
**Criteria**: 6/6 passing (none deferred)
**Deviations**: Out of scope, approved: `project.godot` (`run/main_scene` = the path screen), throwaway `prototypes/path-capture/`; the Back-button header is part of the path screen (approved). Advisory, logged as tech debt (docs/tech-debt-register.md): TD-007 scroll tap-vs-drag on touch; TD-008 flow robustness (ignored start failures, double completion, setup() disconnect); TD-009 zigzag/spacing/hardcoded UI numbers; TD-010 no keyboard/gamepad focus; TD-011 no portrait orientation lock; TD-012 typed-array assign note for story 007. Earlier TD-005 (`*.json` export filter) also applies.
**Test Evidence**: production/qa/evidence/story-006-skill-path-and-unlocks/ (01-fresh.png .. 06-practice-under-header.png, stamp.txt)
**Reviewed by**: self, no independent review
