# Story 044: Dark mode

> **Epic**: sudoku-apprentice
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-29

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

## Implementation Notes

- Add the dark values to story 042's palette. If a screen needs its own color change, the palette is missing an entry.
- Check the system theme API against `docs/engine-reference/godot/` and by use; it is not confirmed there for this project.

---

## Out of Scope

- Other themes or custom colors
- App icon variants

---

## Files

- `src/data/` (palette)
- `src/features/settings/`
- `src/ui/`
- `src/translations/en.pot`, `src/translations/pt_BR.po`
- `tests/unit/`
- `production/qa/evidence/story-044-dark-mode/`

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
