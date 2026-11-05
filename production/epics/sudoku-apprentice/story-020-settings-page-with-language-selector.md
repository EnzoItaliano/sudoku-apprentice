# Story 020: Settings page with language selector

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 8 (settings page to choose the language, remembered)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] The path screen has a Settings button (touch target at least 48 px) that opens the settings page; Back returns to the path screen with the same scroll position.
- [ ] The page lists every language from `languages.json`, each shown by its own name (never translated), with the current one clearly marked.
- [ ] Choosing a language switches the visible text immediately (the settings page and the path screen behind it: title, XP and streak, node labels, buttons), saves it through `SettingsStore`, and survives an app restart.
- [ ] Choosing the language already active changes nothing and saves nothing.
- [ ] With only the language names translated (story 021 not done yet) the page still works: untranslated text falls back to English.
- [ ] Works by touch, keyboard (arrow keys, Tab, Enter/Space, Esc for Back) and gamepad (D-pad, A, B), with a visible focus ring.
- [ ] All new text goes through `tr()`; layout holds at 540x960.
- [ ] Retained screenshots of the settings page and of the path screen after a language switch (English and one other language).

---

## Implementation Notes

- Re-apply text on `NOTIFICATION_TRANSLATION_CHANGED` or the `language_changed` signal from story 019; only the path and settings screens are alive during a switch, because the lesson and practice screens are created fresh when opened.
- Reuse the focus styles and button helpers already used by the path screen.

---

## Out of Scope

- The Portuguese translation: story 021
- Other settings (sound, theme): not planned

---

## Files

- `src/ui/settings/settings_screen.gd`, `src/ui/settings/settings_screen.tscn` (new)
- `src/ui/path/skill_path_screen.gd`, `src/ui/path/skill_path_screen.tscn` (modified)
- `src/app/app_root.gd` (modified)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory), but a UI story's retained screenshot is not.*

**Story Type**: UI
**Required evidence**: retained screenshots of each screen touched in `production/qa/evidence/story-020-settings-page-with-language-selector/`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-019-language-foundation-and-settings-store.md`
- Unlocks: `production/epics/sudoku-apprentice/story-021-brazilian-portuguese-translation.md`

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 4/8 passing (4 deferred to story 021, at the user's request: live language switch and restart; choosing the active language is a no-op; touch, keyboard and gamepad input; screenshot of the path screen after a switch)
**Deviations**: `_flat_box` and the focus-box code are duplicated in `settings_screen.gd`; the "Language" label sits flush against the left edge (both logged as tech debt TD-025, TD-026)
**Test Evidence**: retained screenshots in `production/qa/evidence/story-020-settings-page-with-language-selector/` (test file waived at qa.level minimal)
**Reviewed by**: self, no independent review
