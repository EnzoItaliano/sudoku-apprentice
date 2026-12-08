# Story 039: Camera capture for picture import

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-08

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 11` (camera capture left out of story 029)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal). `docs/engine-reference/godot/current-best-practices.md` mentions camera feed access on Android and nothing more, so check the API by use.

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] Before anything else is built, a check on a real Android phone shows whether a photo can be captured at a resolution the recognizer can read. The result is recorded in this story. If it can't, the story stops and reports to the user.
- [ ] Where the device supports it, the picture-import screen offers taking a photo, next to choosing a picture.
- [ ] The `CAMERA` permission is requested only when the player chooses the camera. Refusing it shows a clear message and leaves choosing a picture and typing working.
- [ ] The capture screen shows a live preview, with a guide for holding the puzzle straight on, and has a way to go back.
- [ ] A captured photo goes through the existing recognizer and correction step, the same as a chosen picture.
- [ ] The photo stays on the device and isn't saved anywhere unless the player does so; nothing goes over the network.
- [ ] A device with no camera, or a desktop without one, doesn't offer the option.
- [ ] Time from capture to the correction step is measured on a real phone. Target: under 2 seconds, as in story 029; if it's missed, report it to the user.
- [ ] All new player-facing text is translatable, with `en` and `pt_BR` entries.

---

## Camera Check (2026-12-08)

Result: **a readable photo can be captured.** Throwaway probe APK (Godot 4.7.2, own package,
uninstalled afterwards) on a real phone, model 2506BPN68G.

- With `CameraServer.monitoring_feeds = true`, two feeds are listed (BACK, FRONT) **before** the
  `CAMERA` permission is granted. `SceneTree.on_request_permissions_result` reports a refusal.
- The back feed offers up to 4096x3072 (`YUV_420_888`). `set_format(i, {})` then
  `feed_is_active = true` delivers frames; datatype `FEED_YCBCR_SEP`.
- A `CameraTexture` with `which_feed = CameraServer.FEED_Y_IMAGE` returns the full frame from
  `get_image()` as `FORMAT_R8` (184 ms). That plane is the grayscale photo.
- The frame is in sensor orientation (feed transform is a quarter turn); one clockwise
  `rotate_90` made it upright with the phone held in portrait.
- `SudokuRecognizer` found the grid on the first try and read all 22 printed digits of a printed
  puzzle; it also put 2 digits in empty cells (print showing through from the back of the page).
  Recognition took 1264 ms. The probe's 5.9 s total included a slow pixel loop and a PNG save that
  the feature does not need.

---

## Phone Result (2026-12-08)

Signed release on the same phone, taps by the user, screenshots and log over adb.

- The choice screen offers "Tirar foto" (`01`); refusing the permission shows the message and keeps
  choosing and typing available (`02`).
- After allowing for the first time the capture screen stays open, upright, with the guide (`03`).
- HOME and return: camera off, back on the choice screen.
- Capture to the correction step: **962 ms** (one measurement; target under 2000 ms) (`04`).
- From the correction step, "Tirar foto" then Back keeps the player's edit.
- The user approved the new pt_BR strings as written.

Not checked on a device: a camera that disconnects mid-use, and a phone or desktop without a camera
(desktop offers no camera by design: Android only). That the photo is never written to disk is from
the code (encoded in memory), not observed on the phone.

---

## Implementation Notes

- From story 029's check: no call was found that opens the phone's camera app and returns a photo. `CameraServer` gives a live feed, which would need the `CAMERA` permission and a capture screen of our own. That came from knowledge of the engine, not from a test, so confirm it first.
- Worth checking: a small Android plugin that launches the camera app could avoid the permission and the capture screen, at the cost of a Gradle build. The project now exports with the prebuilt template. If this looks better, ask the user before switching.
- Adding the permission changes what the app declares for everyone, including players who never use the camera.
- A photo from the camera app can already be chosen through the picker, so this is a convenience, not a new ability. If the first check shows it's costly, stopping is a fair result.
- Accuracy depends on the feed's resolution. The prototype's real photos were full-size.

---

## Out of Scope

- Improving recognition itself
- Live recognition from the preview
- Web export support
- Robustness of the existing import: story 030

---

## Files

src/features/picture_import/camera_source.gd
src/features/picture_import/picture_importer.gd
src/ui/solver/camera_capture_view.gd
src/ui/solver/picture_import_view.gd
src/ui/solver/solver_screen.gd
src/translations/en.pot
src/translations/pt_BR.po
docs/export-notes.md
export_presets.cfg (gitignored)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory). The look is not.*

**Story Type**: UI
**Required evidence**: retained phone screenshots in `production/qa/evidence/story-039-camera-capture/` of the choice, the capture screen and the refused-permission message, plus the phone timing

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-029-picture-import-feature.md`
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-08
**Criteria**: 9/9 passing (none deferred)
**Deviations**: Advisory: that the photo is never written to storage was confirmed from the code only; no camera-less phone or mid-use camera failure was tried; the option is Android only, the preview is grayscale, and the app now declares the CAMERA permission for all users.
**Test Evidence**: `production/qa/evidence/story-039-camera-capture/`
**Run result**: OBSERVED — choice, refused-permission message, live capture screen and correction step (962 ms) on a real phone, `production/qa/evidence/story-039-camera-capture/`
**Reviewed by**: self, no independent review (GDScript specialist engine check during development)
