# Story 030: Picture import robustness and missing checks

> **Epic**: sudoku-apprentice
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-06

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 11`; tech debt TD-041, TD-042, TD-043

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] Freeing the solver screen during a read does not freeze the app for the rest of the read: the worker stops at its next stage (TD-041).
- [ ] A desktop native picker result that arrives after the import view closed or cancelled starts no read (TD-041).
- [ ] The number of digit templates built is reported on a real Android phone, and the digit-template decision is recorded: keep system fonts, or ship fixed glyph images (TD-042).
- [ ] The native desktop picker and the in-engine `FileDialog` fallback are each opened and used to read a picture (TD-043).
- [ ] The no-grid message and the Android picker-failed path are each seen on a phone or emulator (TD-043).
- [ ] The import view is used end to end by keyboard and by gamepad (TD-043).
- [ ] A real WebP file and real JPEGs with EXIF rotation are read correctly (TD-043).
- [ ] The app makes no network connection during a read, shown by a traffic capture on the emulator or phone (TD-043).
- [ ] `android-emulator-correction-step.png` is recaptured with the clear-digit hint. Any screenshot added to the repository shows no personal photo (TD-043).

---

## Implementation Notes

- Cancel: a shared flag checked between the decode, locate and read stages.
- Stale pick: record a generation in `pick()` and ignore a callback if `cancel()` has run since.
- Whether a desktop native dialog leaves the main window usable is unverified. Check it before relying on the stale-pick scenario.
- A real keyboard and controller are needed for the input criterion. A controller is only needed here if story 036 has not already covered this view.

---

## Out of Scope

- Reading tilted photos better, handwriting or pencil marks
- Camera capture: story 039

---

## Files

- `src/features/picture_import/picture_importer.gd`
- `src/features/picture_import/glyph_templates.gd`
- `src/ui/solver/picture_import_view.gd`
- `production/qa/evidence/story-029-picture-import-feature/`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Integration
**Required evidence**: a note of each check's result, with screenshots of what the criteria show on screen

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-029-picture-import-feature.md`
- Unlocks: None
