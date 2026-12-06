# Story 036: Real-device checks

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-06

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP features 1 and 7`; tech debt TD-016, TD-018, TD-031

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] On a real phone, pressing HOME and resuming, and the back button, lose no progress across a restart of the app (TD-016).
- [ ] The app is checked in at least one other web browser, with its result recorded (TD-016).
- [ ] On a real phone the app stays in portrait, and rendering shows nothing wrong, including the canvas shader the emulator's GPU could not link (TD-018).
- [ ] A release signing key exists, kept out of git, and a signed release APK installs and runs on the phone (TD-018).
- [ ] With unlock-all off, the pack completion message is seen on screen (TD-031).
- [ ] With unlock-all off, solving a pack puzzle and solving the daily challenge are each still recorded after reopening the app (TD-031).

---

## Implementation Notes

- Needs the user: a phone and a decision on where the signing key lives. The Xiaomi 15T Pro (Android 16) is already set up for adb.
- Real-controller check dropped: the user decided on 2026-11-06 that this app doesn't need a controller. The gamepad code stays as it is (TD-010 closed).
- Already done on that phone: installed over adb and ran the picture import in a debug build. Portrait lock and rendering weren't specifically checked.
- `export/android/java_sdk_path` is empty in the editor settings, although `docs/android-setup.md` says it's set. Set it, or a normal export fails.
- The app doesn't save while `unlock_all_for_testing` is on, so test these with it off. That setting is still an uncommitted local change in `src/app/app_root.tscn`.
- The Android preset is in the gitignored `export_presets.cfg`.

---

## Out of Scope

- Store listing and release process
- App icon: story 038

---

## Files

docs/android-setup.md
docs/export-notes.md

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Integration
**Required evidence**: a results note and phone screenshots in `production/qa/evidence/story-036-real-device-checks/`, or a playtest record in `production/qa/playtests/`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-06
**Criteria**: 6/6 passing (none deferred)
**Deviations**: Advisory: the pack completion message and daily challenge checks used a test build with one empty cell per puzzle; progress saving was checked on the debug build, not repeated on the release.
**Test Evidence**: `production/qa/evidence/story-036-real-device-checks/`
**Run result**: OBSERVED — signed release running on a real Android 17 phone, pack completion message, daily done, and the Web build in Brave, `production/qa/evidence/story-036-real-device-checks/`
**Reviewed by**: self, no independent review
