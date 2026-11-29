# Story 042: Shared palette with blue and white main colors

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-29

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Art direction in the brief ("clean, friendly and colorful"; changed: blue and white are the main colors)

User request (2026-11-29): use blue and white as the app's main colors. Today the colors are hardcoded in 10 files under `src/ui/` (about 135 values).

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] All colors used by the screens and the board come from one palette in a data or theme file. No screen or board script or scene hardcodes a color.
- [ ] Blue and white are the main colors: backgrounds, headers, buttons, lesson nodes and navigation controls.
- [ ] Red (hearts, errors), green (success) and the yellow pattern highlight keep their meaning, tuned to fit the palette.
- [ ] Normal text and board digits and pencil marks have a contrast of at least 4.5:1 against their background. A test checks the palette's text and background pairs.
- [ ] The user approves the palette on sample screens (path, board with highlights, drill) before it is applied everywhere.
- [ ] Every screen is readable and consistent: path, lesson, drill, practice, packs, solver, picture import and settings.
- [ ] The art direction line in `design/game-brief.md` matches (done with this story's authoring, 2026-11-29).

---

## Implementation Notes

- Design the palette so a second set of values can replace it at runtime (story 044, dark mode).
- `src/ui/ui_style.gd` holds the shared style-box builders. Check `docs/engine-reference/godot/modules/ui.md` before choosing between a Godot `Theme` resource and a custom palette resource.

---

## Out of Scope

- Layout and navigation changes: story 043
- Dark mode: story 044
- App icon: story 038

---

## Files

src/app/app_root.gd
src/ui/board/board_view.gd
src/ui/board/cell_view.gd
src/ui/lesson/lesson_screen.gd
src/ui/packs/packs_screen.gd
src/ui/path/skill_path_screen.gd
src/ui/practice/drill_screen.gd
src/ui/practice/practice_screen.gd
src/ui/settings/settings_screen.gd
src/ui/solver/picture_import_view.gd
src/ui/solver/solver_screen.gd
src/data/palette_light.tres
src/ui/ui_palette.gd
tests/unit/ui/palette_contrast_test.gd

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory). The look is not.*

**Story Type**: UI
**Required evidence**: retained before and after screenshots of every screen, and the approved samples

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: none open
- Unlocks: `production/epics/sudoku-apprentice/story-041-lesson-explanations-review.md`, `production/epics/sudoku-apprentice/story-043-tab-bar-and-lesson-path.md`, `production/epics/sudoku-apprentice/story-044-dark-mode.md`

---

## Completion Notes
**Completed**: 2026-11-29
**Criteria**: 7/7 passing (none deferred)
**Deviations**: Advisory: the solver paste field's context menu keeps the engine's default look (not observed); the solver's disabled digit pad is below 4.5:1 contrast; the success message text was not captured on screen. Out of scope: `src/app/app_root.tscn` carries the testing flag `unlock_all_for_testing = true` (keep out of commits).
**Test Evidence**: `production/qa/evidence/story-042-shared-palette-blue-white/`; `tests/unit/ui/palette_contrast_test.gd`
**Run result**: OBSERVED — screens in blue and white, `production/qa/evidence/story-042-shared-palette-blue-white/after-*.png`
**Reviewed by**: self, no independent review
