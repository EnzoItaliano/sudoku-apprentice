# Story 039: Camera capture for picture import

> **Epic**: sudoku-apprentice
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-06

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

- `src/features/picture_import/` (new: camera capture)
- `src/ui/solver/picture_import_view.gd`
- `src/translations/en.pot`, `src/translations/pt_BR.po`
- `export_presets.cfg` (gitignored; `CAMERA` permission)
- `production/qa/evidence/story-039-camera-capture/`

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
