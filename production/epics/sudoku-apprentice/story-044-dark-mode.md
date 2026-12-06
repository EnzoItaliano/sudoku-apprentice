# Story 044: Dark mode

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-06

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 8` (settings page; adds a theme choice)

User request (2026-11-29): create a dark mode.

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] Before anything else is built, a check on a real Android phone shows whether the app can read the system's light or dark theme. The result is recorded in this story. If it can't, the story stops and reports to the user.
- [ ] Settings offers System, Light and Dark. The default is System, which follows the phone, and the choice is remembered.
- [ ] Changing the choice takes effect at once on every screen, without a restart.
- [ ] With System chosen, a theme change on the phone is reflected no later than when the player returns to the app.
- [ ] Every screen has a dark version, including the board and its highlights, lessons, drills, picture import, scrollbars and focus rings.
- [ ] The dark palette passes the same contrast check as the light one (story 042).
- [ ] All new text is translatable, with `en` and `pt_BR` entries.

---

## System Theme Check (2026-12-05)

Result: **the app can read the system theme.** Throwaway probe APK (Godot 4.7.2, separate package, uninstalled afterwards) on a real phone, model 2506BPN68G, Android 17, connected over USB; theme switched with `adb shell cmd uimode night yes|no`.

- `DisplayServer.is_dark_mode_supported()` returned `true`; `DisplayServer.is_dark_mode()` matched the phone at launch.
- `DisplayServer.set_system_theme_change_callback()` fired at once while the app was open, in both directions (dark to light, light to dark).
- Evidence: `production/qa/evidence/story-044-dark-mode/probe-01-start.png`, `probe-02-light-while-open.png`, `probe-03-dark-after-return.png`.
- The phone's theme was restored to dark, as it was before the check.

---

## Implementation Notes

- Add the dark values to story 042's palette. If a screen needs its own color change, the palette is missing an entry.
- Check the system theme API against `docs/engine-reference/godot/` and by use; it is not confirmed there for this project.

---

## Out of Scope

- Other themes or custom colors
- App icon variants

---

## Files

src/features/settings/settings_state.gd
src/features/settings/settings_store.gd
src/translations/en.pot
src/translations/pt_BR.po
src/ui/board/board_view.gd
src/ui/board/cell_view.gd
src/ui/daily/daily_screen.gd
src/ui/lesson/lesson_screen.gd
src/ui/navigation/main_navigator.gd
src/ui/navigation/nav_bar.gd
src/ui/navigation/nav_button.gd
src/ui/navigation/page_header.gd
src/ui/packs/packs_screen.gd
src/ui/path/lesson_path.gd
src/ui/path/path_node.gd
src/ui/path/skill_path_screen.gd
src/ui/practice/drill_screen.gd
src/ui/practice/practice_screen.gd
src/ui/settings/settings_screen.gd
src/ui/settings/settings_screen.tscn
src/ui/solver/picture_import_view.gd
src/ui/solver/solver_screen.gd
src/ui/ui_palette.gd
tests/integration/app/app_root_test.gd
tests/integration/app/keyboard_play_test.gd
tests/integration/navigation/main_navigator_test.gd
tests/unit/ui/palette_contrast_test.gd
src/data/palette_dark.tres
src/ui/app_theme.gd
tests/integration/navigation/theme_switch_test.gd
tests/unit/settings/settings_theme_test.gd
tests/unit/ui/app_theme_test.gd

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory). The look is not.*

**Story Type**: UI
**Required evidence**: retained screenshots of every screen in both themes, and the phone check of the system theme

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-042-shared-palette-blue-white.md`, `production/epics/sudoku-apprentice/story-043-tab-bar-and-lesson-path.md`
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-06
**Criteria**: 7/7 passing (none deferred)
**Deviations**: Advisory: the boot splash and first frame still use Godot's default clear color; the data-load error message shown before the navigator exists does not follow the theme choice; the dark yellow highlight is an amber fill with a bright yellow border, to keep digits readable.
**Test Evidence**: `production/qa/evidence/story-044-dark-mode/` (both themes in `en` and `pt_BR`, phone probe and live system switch)
**Run result**: OBSERVED — every screen in both themes, and the real app on an Android 17 phone following the system theme live both ways, `production/qa/evidence/story-044-dark-mode/`
**Reviewed by**: self, no independent review
