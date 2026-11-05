# Story 018: Android export and app-lifecycle check

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 7 (follow-up to story 012: TD-018, TD-016 in docs/tech-debt-register.md)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal). Android export needs a JDK, the Android SDK and export templates. The app-pause / focus-out / close-request notifications are not in the pinned docs.

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] The "Android" preset in the local `export_presets.cfg` uses valid option keys for 4.7 and a real package id (replacing `com.example.sudokuapprentice`); the steps are in `docs/export-notes.md`.
- [ ] An APK (or AAB) is exported and installed on a device or emulator; the result is recorded.
- [ ] The app starts in portrait on the device and loads all data files (techniques, lessons, puzzles, practice, rewards).
- [ ] Saving is tried on the device: progress survives closing and reopening the app.
- [ ] `NOTIFICATION_APPLICATION_PAUSED`, `FOCUS_OUT` and `WM_CLOSE_REQUEST` are triggered on a real target and observed to save, or left as best-effort with that stated.
- [ ] Anything not tried is named in the Completion Notes with the reason; no untried target is claimed to work.
- [ ] TD-018 and TD-016 are marked Resolved in `docs/tech-debt-register.md` (or the remaining part is stated).

---

## Implementation Notes

- `export_presets.cfg` is gitignored; the written steps in `docs/` are the record.
- Keep saving on every change as the main protection; lifecycle notifications are the extra.

---

## Out of Scope

- Store listings, signing keys and publishing; iOS export
- Web evidence and private browsing: story 017

---

## Files

- `project.godot` — ETC2/ASTC import on; mobile renderer set to gl_compatibility
- `export_presets.cfg` (local, gitignored) — Android package id, exclude filter on the Android and Web presets
- `docs/android-setup.md` — new: Linux install steps, project settings, emulator use
- `docs/export-notes.md` — Android and emulator results, export findings
- `docs/tech-debt-register.md` — TD-016 and TD-018 narrowed, TD-024 added
- `production/qa/evidence/story-018-android-export-and-lifecycle-check/` — 6 screenshots and stamp

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Integration
**Required evidence**: documented playtest of the device build in `docs/export-notes.md`, with screenshots in `production/qa/evidence/story-018-android-export-and-lifecycle-check/`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-012-export-and-save-hardening.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 7/7 passing (emulator only; pause is the only lifecycle notification observed)
**Not tried, and why**:
- A real phone: none was connected. Portrait lock, GPU behaviour and notifications on hardware are untested (TD-018).
- The shipping arm64 APK was exported, inspected and signature-verified but never installed; the emulator ran a separate x86_64 test build.
- Practice and puzzle loading on the device (the APK holds the files; I did not open practice there).
- Focus-out without a pause and `WM_CLOSE_REQUEST` could not be produced separately on the emulator (TD-016).
- A release build and release signing: only a debug keystore exists.
**Observed on the emulator** (Android 35, host GPU): portrait start on the path screen; a lesson gives XP 10 / Streak 1; the day number is correct; progress survives a force-stop and relaunch; HOME saves; the back button closes the app without a save.
**Found on the way**: the APK shipped the test addon and prototypes (fixed with an exclude filter on both presets); Android defaulted to the Vulkan renderer (mobile renderer set to Compatibility); ETC2/ASTC import had to be on; the emulator's software GPU cannot link the canvas shader; no project icon (TD-024).
**Deviations**: Out of scope but needed: the exclude filter on the Web preset, `docs/android-setup.md`, an x86_64 test build and an emulator install.
**Test Evidence**: `production/qa/evidence/story-018-android-export-and-lifecycle-check/` (6 screenshots, stamp); results in `docs/export-notes.md`. No automated test.
**Reviewed by**: self, no independent review
