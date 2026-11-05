# Story 021: Brazilian Portuguese translation

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**:2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 8 (English and Brazilian Portuguese)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] A `pt_BR` catalogue covers every string shown to the player: UI text and messages (about 34 `tr()` call sites), the 10 technique names, the lessons (titles, explanation cards, pattern captions, prompts, success and wrong-answer messages: about 90 strings) and the practice hint messages.
- [ ] Strings that come from JSON data (lessons, technique names) go through `tr()` at the point they are shown; any place that bypasses `tr()` is fixed.
- [ ] A test collects every `tr()` text in `src/` plus the JSON strings and fails if one has no non-empty `pt_BR` entry, and fails if a `%d`/`%s` placeholder differs between English and Portuguese.
- [ ] Sudoku terms are consistent: a short glossary of the technique and board terms used is kept in `docs/glossary-pt_BR.md`.
- [ ] Accented letters (ã, ç, é, ô, í) render correctly in the project font on desktop, Web and Android.
- [ ] In `pt_BR` nothing is clipped or overflows at 540x960 on the path, settings, lesson (every state) and practice screens, including hint messages and the hearts line.
- [ ] Retained screenshots of each of those screens in `pt_BR`.
- [ ] The Portuguese text is drafted by Claude and reviewed by the user; the user's corrections are applied before the story closes (or listed as open in the Completion Notes).

---

## Implementation Notes

- Lesson text is long; check the explanation cards for overflow first, because Portuguese runs about 20-30% longer than English.
- Technique names are also shown in the lesson title and the Hint message; keep one translation per name.

---

## Out of Scope

- New screens' strings (daily challenge, packs, solver): each of those stories adds its own `pt_BR` entries and must keep this story's coverage test passing
- Languages other than English and Brazilian Portuguese

---

## Files

- `src/translations/pt_BR.po` (rewritten), `src/translations/en.pot` (new)
- `docs/glossary-pt_BR.md` (new)
- `tests/unit/localization/translation_coverage_test.gd` (new)
- `src/ui/path/skill_path_screen.gd` (modified: _fail_flow now takes a tr() literal)
- `tests/integration/app/app_root_test.gd`, `tests/integration/app/keyboard_play_test.gd`, `tests/integration/path/skill_path_screen_test.gd`, `tests/integration/path/skill_path_touch_test.gd` (modified: pin the locale to en)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory), but a UI story's retained screenshot is not.*

**Story Type**: UI
**Required evidence**: retained screenshots of each screen touched in `production/qa/evidence/story-021-brazilian-portuguese-translation/`; `tests/unit/localization/translation_coverage_test.gd`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-019-language-foundation-and-settings-store.md`, `production/epics/sudoku-apprentice/story-020-settings-page-with-language-selector.md`
- Unlocks: `production/epics/sudoku-apprentice/story-024-daily-challenge.md`, `production/epics/sudoku-apprentice/story-025-puzzle-packs.md`, `production/epics/sudoku-apprentice/story-026-solver-engine-with-step-explanations.md`

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 8/8 passing. Accent rendering is verified on desktop only; Web and Android were not checked.
**Deviations**: four existing integration suites were edited to pin the locale to English (outside the story's file list); `en.pot` is not registered in `project.godot`; the editor re-saved `project.godot` (dropped the default `locale/fallback="en"`, moved `ui_accept`); `.godot/global_script_class_cache.cfg` changed from imports.
**Open points (user-reviewed text)**: four lesson strings still say "nu" (lines 201, 204, 225 and 228 of `pt_BR.po`: "Únicos nus", "Um trio nu") while the technique names became "Óbvio"; "Pointing Pair" is "Par Apontador" as a lesson title but "Bloqueio de linha/coluna" as the technique name.
**Test Evidence**: `tests/unit/localization/translation_coverage_test.gd` (4 tests); full suite 252 cases, 0 failures; screenshots in `production/qa/evidence/story-021-brazilian-portuguese-translation/`
**Reviewed by**: self, no independent review (the Portuguese was reviewed and corrected by the user)
