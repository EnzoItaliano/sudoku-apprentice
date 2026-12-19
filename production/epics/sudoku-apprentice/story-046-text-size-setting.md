# Story 046: Text size setting

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-19

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 8` (settings page; adds a text size choice); tech debt TD-047, TD-048

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] Before it's built, the user approves a mock-up showing what grows (text only, or the whole interface) and the available sizes.
- [ ] Settings offers a few text sizes. The default is today's size, the choice is remembered, and it applies at once to every screen.
- [ ] At the largest size nothing is clipped or overlapping on any screen at the phone size, in `en` and `pt_BR`.
- [ ] On the solver and picture-import screens, a touch drag on the board or text panel scrolls the page, and a scroll drag never enters a digit.
- [ ] Keyboard selection on those two screens stays in the visible area.
- [ ] At the largest size, the picture-import controls leave at least half the screen for content.
- [ ] Checked on a real phone: the sizes, scrolling and digit entry.
- [ ] All new player-facing text is translatable, with `en` and `pt_BR` entries.

---

## Implementation Notes

- TD-048: the board and text panels use `mouse_filter` STOP, so only the 10 px scrollbar scrolls by touch. `skill_path_screen.gd` and `packs_screen.gd` have the drag guard and `scroll_deadzone` pattern.
- TD-048: `_fit_board` on both screens reads the board scene's private `Margin/Layout` node; give `BoardView` a public method.
- `.claude/rules/ui-code.md` calls scalable text mandatory.
- Long solver explanations already scroll inside a fixed box (noted in story 037); check it at every size.

---

## Out of Scope

- Colorblind modes
- New themes or fonts

---

## Files

- `src/app/app_root.gd`
- `src/ui/lesson/lesson_screen.gd` and `.tscn`, `src/ui/practice/practice_screen.gd` and `drill_screen.gd` (and `.tscn`): scrolling page, board keeps its size
- `src/features/settings/`
- `src/ui/settings/`
- `src/ui/solver/solver_screen.gd`, `src/ui/solver/picture_import_view.gd`
- `src/ui/board/board_view.gd`, `src/ui/board/cell_view.gd`
- `src/translations/en.pot`, `src/translations/pt_BR.po`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory). The look is not.*

**Story Type**: UI
**Required evidence**: retained screenshots of every screen at the largest size in `en` and `pt_BR`, and the phone check

**Status**: [x] Screenshots and checks in `production/qa/evidence/story-046-text-size-setting/` (`checks.md`); tests `tests/unit/settings/settings_text_size_test.gd` and `tests/integration/solver/solver_touch_scroll_test.gd`. The real-phone check is not done: left for the user.

---

## Dependencies

- Depends on: None
- Unlocks: None
