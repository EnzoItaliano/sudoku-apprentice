# Story 012: Export and save hardening

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 7 (follow-up to stories 002, 004, 005, 006, 007: TD-005, TD-011, TD-013, TD-014, TD-016 in docs/tech-debt-register.md)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal). Export templates (and the Android SDK for Android) must be installed; check what is available before promising anything.

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*The app has never been exported, so web and mobile behaviour is unverified. Report what was actually tried; never claim an untried target works:*

- [ ] A Web export preset exists locally and its non-resource filter includes `*.json`; the steps (presets, filter, how to export and run) are written in `docs/` because `export_presets.cfg` is gitignored.
- [ ] An exported Web build starts on the path screen and loads the techniques, lessons, puzzles, practice settings and rewards (no missing data), checked by running the export and reporting what was seen.
- [ ] Android: a preset with the same filter and a portrait orientation lock (`display/window/handheld/orientation`), exported if the tools are installed; if not, the Completion Notes say exactly what could not be tried and why.
- [ ] Portrait orientation is set in the project settings.
- [ ] `ProgressStore.save()` returns false and leaves the previous save intact when writing the temporary file fails (simulated failure).
- [ ] A save with numbers above a stated bound (xp, streak, day) or a `last_played_day` more than one day in the future is rejected as corrupt (fresh state); the bounds are documented constants.
- [ ] The day number is either verified on each export target or computed from the local date/time in a platform-independent way; the choice is recorded.
- [ ] Save and restore is tried in the Web build (progress survives a page reload) and the result recorded, including private-browsing behaviour if it can be checked.
- [ ] `verify_save.gd` and `verify_progress.gd` (extended for the new save checks) pass.

---

## Implementation Notes

- A web `user://` save reaches IndexedDB asynchronously; a write just before closing the tab can be lost. Saving on every change is the mitigation already in place.
- `NOTIFICATION_APPLICATION_PAUSED` and `FOCUS_OUT` are not in the pinned docs and were never triggered: observe them on a real target or leave them as best-effort.
- Recover from the `.tmp` file only if it is cheap and safe; otherwise leave it.

---

## Out of Scope

- Store listings, signing keys and publishing
- iOS export (needs a Mac and a developer account)
- Cloud sync, accounts, leaderboards

---

## Files

- `src/features/progress/progress_store.gd`
- `src/features/progress/progress_state.gd`
- `project.godot` (portrait orientation line)
- `docs/export-notes.md` (new)
- `export_presets.cfg` (new, local, gitignored)
- `prototypes/progress-save/verify_save.gd` (new save checks)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory, never "must exist and pass").*

**Story Type**: Integration
**Required evidence**: `tests/integration/export_save/export_save_test.gd` or a documented playtest of the exported builds

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-007-local-progress-save.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 8/9 passing (AC-3 Android not tried)
**Android, not tried**: no JDK and no Android SDK are installed on the dev machine, so no APK was exported. The "Android" preset exists locally (include filter `*.json`, portrait) but its option keys are untested and its package id is a placeholder. Portrait orientation is set in `project.godot`.
**Web results (user-reported, no retained screenshots)**: the Web build exports; its pack holds techniques, practice, rewards, 10 lessons and 10 puzzles; the user reports it starts on the path screen, shows the right local day and keeps progress across a reload. Private-browsing behaviour was not reported. The local-calendar-date day number was chosen over the time-zone bias.
**Deviations**: Advisory: no retained Web screenshots; `docs/export-notes.md` verification results still TBD. Out of scope: `prototypes/progress-save/verify_save.gd` changed instead of a `tests/integration/` file. Logged as TD-018 and TD-019 in `docs/tech-debt-register.md`.
**Test Evidence**: waived at qa.level minimal; `verify_save.gd` and `verify_progress.gd` pass
**Reviewed by**: self, no independent review
