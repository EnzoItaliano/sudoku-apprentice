# Story 043: Bottom tab bar and winding lesson path

> **Epic**: sudoku-apprentice
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-29

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 6` (skill path), plus reaching features 8 to 11

User request (2026-11-29): the app needs navigation, and the stacked buttons on the main page (Settings, Daily challenge, Puzzle packs, Solver) look bad.

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] The user approves a mock-up of the Learn tab and the tab bar before it is built.
- [ ] A bar at the bottom has five tabs: Learn, Daily, Packs, Solver, Settings, each with an icon and a label. The current tab is marked by more than color.
- [ ] The stacked buttons are gone from the main page.
- [ ] The tab bar is hidden during a lesson, a drill session or a puzzle. Back returns to the tab the player came from.
- [ ] On Android, Back from any other tab goes to Learn.
- [ ] Learn shows XP and streak at the top, then a winding path of round numbered nodes joined by a line, each with the technique's name. Locked, available and done differ by more than color.
- [ ] Learn keeps its scroll position when the player comes back to it.
- [ ] The Daily tab shows today's status and XP reward, with a start button.
- [ ] Unlocks, progress, daily challenge, packs, solver and settings work as before.
- [ ] Everything works by touch and keyboard, with tap targets at least the board's minimum, inside the phone's safe area.
- [ ] All new or changed text is translatable, with `en` and `pt_BR` entries, and fits at the phone size in both.

---

## Implementation Notes

- `src/ui/path/skill_path_screen.gd` currently both draws the path and switches between screens. Consider separating navigation from the path.
- Icons must be original and simple.
- Existing integration tests drive the path screen; update them to the new structure without weakening what they check.
- The existing gamepad code stays; no gamepad checks are needed.

---

## Out of Scope

- Changes inside the lesson, drill, puzzle, packs or solver screens beyond what navigation needs
- Colors: story 042
- Dark mode: story 044

---

## Files

- `src/ui/path/`
- `src/ui/navigation/` (new)
- `src/ui/daily/` (new)
- `src/app/`
- `src/translations/en.pot`, `src/translations/pt_BR.po`
- `tests/integration/`
- `production/qa/evidence/story-043-tab-bar-and-lesson-path/`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory). The look is not.*

**Story Type**: UI
**Required evidence**: retained screenshots of the five tabs in `en` and `pt_BR`, the path with locked, available and done nodes, and a lesson with the bar hidden

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-042-shared-palette-blue-white.md`, `production/epics/sudoku-apprentice/story-041-lesson-explanations-review.md` (order chosen by the user)
- Unlocks: `production/epics/sudoku-apprentice/story-044-dark-mode.md`
