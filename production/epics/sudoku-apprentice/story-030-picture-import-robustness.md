# Story 030: Picture import robustness and missing checks

> **Epic**: sudoku-apprentice
> **Status**: Complete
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
- [ ] The number of digit templates built is reported on a real Android phone, and the digit-template decision is recorded: keep system fonts, or ship fixed glyph images (TD-042). **Decision, user, 2026-11-06: keep system fonts.** 72 templates on desktop, the emulator and one real phone; ship glyph images only if another phone reads noticeably worse.
- [ ] The native desktop picker and the in-engine `FileDialog` fallback are each opened and used to read a picture (TD-043).
- [ ] The no-grid message is seen on a phone or emulator, and the picker-failed message is seen on one in a forced build. With no document app, Android closes the app before any script runs: a known engine limit, accepted by the user 2026-11-06 (TD-045, TD-043).
- [ ] The import view is used end to end by keyboard (TD-043). Gamepad dropped: the user decided on 2026-11-06 that this app doesn't need a controller.
- [ ] A real WebP file is read correctly, and JPEGs with EXIF rotation are read correctly using made files with a failing no-tag control, plus a sideways photo from a real phone. The test phone writes orientation 0, so no camera-rotated file was read: accepted by the user 2026-11-06 (TD-043, TD-046).
- [ ] The app makes no network connection during a read, shown by a per-app packet count on the emulator or phone with a passing control, no `INTERNET` permission and a refused socket. The user accepted this in place of a packet capture on 2026-11-06, because both emulator capture routes failed their control (TD-043).
- [ ] `android-emulator-correction-step.png` is recaptured with the clear-digit hint. Any screenshot added to the repository shows no personal photo (TD-043).

---

## Implementation Notes

- Cancel: a shared flag checked between the decode, locate and read stages.
- Stale pick: record a generation in `pick()` and ignore a callback if `cancel()` has run since.
- Whether a desktop native dialog leaves the main window usable is unverified. Check it before relying on the stale-pick scenario.
- A real keyboard is needed for the input criterion.

---

## Out of Scope

- Reading tilted photos better, handwriting or pencil marks
- Camera capture: story 039

---

## Files

- `src/features/picture_import/picture_importer.gd`
- `src/features/picture_import/sudoku_recognizer.gd`
- `src/features/picture_import/glyph_templates.gd`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Integration
**Required evidence**: a note of each check's result, with screenshots of what the criteria show on screen

**Status**: [x] Created: `checks.md` and 6 screenshots in `production/qa/evidence/story-030-picture-import-robustness/`

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-029-picture-import-feature.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-06
**Criteria**: 9/9 passing as reworded (gamepad, packet capture, real picker-failed route and camera-rotated EXIF file were reworded or dropped by the user's decisions)
**Deviations**: Advisory: the keyboard and late-pick results are the user's reports with no log or screenshot; the `FileDialog` fallback was opened and read by script; freeing during a read was timed on desktop only. Out of scope: `sudoku_recognizer.gd` added to `## Files`; `docs/tech-debt-register.md` (TD-045, TD-046 added; TD-010, TD-041 to TD-043 closed) and story 036 edited.
**Test Evidence**: waived at `qa.level: minimal`; results and screenshots in `production/qa/evidence/story-030-picture-import-robustness/`
**Reviewed by**: self, no independent review
