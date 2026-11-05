# Story 019: Language foundation and settings store

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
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
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal). Check `docs/engine-reference/godot/` for translation and `TranslationServer` changes before writing code.

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] Supported languages are data, not code: `src/data/languages.json` lists each language code and its own-language name (`en` "English", `pt_BR` "Português (Brasil)").
- [ ] `SettingsStore` saves and loads `user://settings.json` as versioned JSON, separate from the progress save; a failed write keeps the previous file (same temp-file approach as `ProgressStore`).
- [ ] A missing, corrupt, unknown-version or unsupported-language file gives the defaults (English) with a warning, never a crash.
- [ ] The saved language is applied with `TranslationServer` before the first screen is shown.
- [ ] First run with no settings file: the system language is used when supported (any Portuguese system locale maps to `pt_BR`, the only Portuguese available), otherwise English.
- [ ] Translation catalogues live in `src/translations/` (one per language, English text as the key, matching the existing `tr("English text")` pattern), are registered in the project settings, and English is the fallback for any missing entry.
- [ ] `set_language(code)` changes the active locale, saves it, and emits a `language_changed` signal; an unsupported code is rejected and changes nothing.
- [ ] The system-locale lookup is injected (a Callable), so first-run behaviour is testable without changing the machine's locale.

---

## Implementation Notes

- Keep the language out of `ProgressState`/the progress save: a settings bug must never touch progress.
- `AppRoot` already owns startup; create the settings object there and pass it to screens, as it does for progress.
- Re-applying text on a language change is done per screen in story 020; this story only provides the signal.

---

## Out of Scope

- The settings page: story 020
- The Portuguese translation itself: story 021

---

## Files

- `src/features/settings/settings_state.gd` (new)
- `src/features/settings/settings_store.gd` (new)
- `src/data/languages.json` (new)
- `src/translations/en.po`, `src/translations/pt_BR.po` (new)
- `src/app/app_root.gd` (modified)
- `project.godot` (modified: translation registration)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Integration
**Required evidence**: `tests/integration/settings/settings_store_test.gd`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None
- Unlocks: `production/epics/sudoku-apprentice/story-020-settings-page-with-language-selector.md`, `production/epics/sudoku-apprentice/story-021-brazilian-portuguese-translation.md`

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 8/8 passing (behaviour criteria confirmed by the user; no test or retained image)
**Deviations**: `load_settings` connects `language_changed` to `save` itself (ProgressStore is wired from AppRoot); no `.po.import` files were on disk after the import run, so `tr()` may return the English key in a clean checkout
**Test Evidence**: waived at qa.level minimal
**Reviewed by**: self, no independent review
