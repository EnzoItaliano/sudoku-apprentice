# Story 029: Picture import on the solver screen

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-06

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 11 (enter a puzzle from a picture, offline)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: `docs/engine-reference/godot/` does not cover `Image` loaders, EXIF handling, Android file access or file pickers. Check them by use on the target platform, and confirm the picker's behaviour on Android before building on it.

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] On Android and desktop, the solver screen lets the player choose a picture file and sends it to the recognizer. Camera capture is included only if the implementation-time check below finds it simple; otherwise it goes to a new story.
- [ ] Only the permissions that the chosen route needs are requested, and refusing them leaves typed and pasted entry working.
- [ ] Recognition runs fully offline, with no network call and no cloud service, and the UI stays responsive while it runs.
- [ ] The recognized puzzle opens in a correction step before solving, with the picture visible for comparison and unsure cells clearly marked. The player can change any cell, not only the marked ones.
- [ ] The correction step asks the player to compare the whole grid with the picture, because a printed digit lost to glare can read as an empty cell with no unsure mark (accepted by the user in story 028).
- [ ] After correction, the puzzle goes to the existing solver flow through `SolverScreen.load_puzzle()`, and an invalid puzzle shows the screen's existing error handling.
- [ ] When no grid is found, or the file can't be read, the player sees a clear message with two ways forward: try another picture or type the puzzle. The screen doesn't show a partial puzzle.
- [ ] Time from choosing a full-size photo to the correction step is measured on a real Android phone and recorded in the evidence. Target: under 2 seconds; if it's missed, report it to the user rather than closing the story.
- [ ] All new player-facing text is translatable, with `en` and `pt_BR` entries.

---

## Implementation Notes

- Rewrite the recognizer to production standards in `src/`; do not import from or copy unreviewed code out of `prototypes/picture-import/` (`.claude/rules/prototype-code.md`). Use its README as the design input: pipeline, confidence rule and measured limits.
- Keep template matching, the method the prototype chose: it needs no training step or weights file. Its accuracy matched the classifier's on all 8 photos.
- Bugs the engine check found in the prototype, to avoid in the rewrite: don't rotate an image after a failed JPEG decode, and bounds-check the EXIF parser.
- Prototype results to design around (8 photos from one booklet, one phone, daylight):
  - Straight photos: 97.12% of cells and 122/122 printed digits, but only 2 of 6 fully correct. Expect about 2 false digits in empty cells per photo, and about 2 correct cells flagged.
  - Tilted photos are unreliable: one read 74/81 and one found no grid, with the cause not investigated. Tell the player that straight-on pictures work best.
  - Handwriting and pencil marks are not read, and only one printed font was tested on real photos.
- Picker and camera check: find out what Godot 4.7 offers on Android for picking a file and taking a photo, then record the route chosen in this story before building on it.
- **Route chosen (checked 2026-11-06 on Godot 4.7.2):**
  - **Picker: `DisplayServer.file_dialog_show()`, gated on `FEATURE_NATIVE_DIALOG_FILE`, on Android and desktop.** On Android the 4.7.2 export template holds `org.godotengine.godot.io.FilePicker`, which uses `android.intent.action.OPEN_DOCUMENT`, so the system picker grants access to the one chosen file. It needs no storage permission, so the app requests none and there is nothing to refuse. Reading the returned path goes through `FileAccess` (`FileAccessFilesystemJAndroid` and `FileAccessHandler` are in the template). Checked by use on the Android 15 emulator (x86_64 debug build, not a real phone): `FEATURE_NATIVE_DIALOG_FILE` is true, the document picker opened, the JPEGs could be chosen, the file was read through the returned path, and the same puzzle came out as on desktop. Installed with no runtime permissions listed. The `--doctool` descriptions are empty, so the filter string `patterns;description;mime types` is checked by this use only.
  - **Desktop fallback:** an in-engine `FileDialog` when the native dialog is unavailable. It is not used on Android, because it would need storage permission.
  - **Camera: not built, goes to a new story.** Godot has no call that opens the phone's camera app and returns a photo. `CameraServer` gives a live feed and would need the `CAMERA` permission and a capture screen of our own, which is not simple. A photo taken with the phone's camera app can already be chosen through the picker.

---

## Out of Scope

- Reading handwriting or pencil marks
- Improving recognition of tilted photos, unless it's needed to meet the criteria above
- Web export support
- Cloud recognition (excluded by the brief)
- The solver itself: stories 026 and 027

---

## Files

- `src/features/picture_import/` (new: `picture_decoder.gd`, `recognition_result.gd`, `grid_locator.gd`, `digit_reader.gd`, `glyph_templates.gd`, `sudoku_recognizer.gd`, `picture_importer.gd`, and their `.uid` files)
- `src/ui/solver/picture_import_view.gd` and `.uid` (new)
- `src/ui/solver/solver_screen.gd`, `src/ui/solver/solver_screen.tscn` (changed: Picture button and import flow)
- `src/translations/en.pot`, `src/translations/pt_BR.po` (changed: 20 new strings; `en.po` needs none, English text is the key)
- `production/qa/evidence/story-029-picture-import-feature/` (screenshots and stamp)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory). The look is not.*

**Story Type**: UI
**Required evidence**: retained screenshots in `production/qa/evidence/story-029-picture-import-feature/` of the picture choice, the correction step and the no-grid message, plus the real-phone timing

**Status**: [x] Created: screenshots and `real-phone-timing.md` in `production/qa/evidence/story-029-picture-import-feature/`

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-027-solver-screen.md`, `production/epics/sudoku-apprentice/story-028-picture-import-prototype-and-decision.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-06
**Criteria**: 9/9 passing (none deferred). Real-phone timing is the user's stopwatch on a Xiaomi 15T Pro: 0.97, 0.96, 0.83 and 0.83 s on four different photos, against the 2 s target.
**Deviations**: Advisory: the picker route was recorded after the recognizer work began; the emulator correction-step image predates the clear-digit hint; engine-check items (closing mid-read, late desktop pick, system fonts on other phones) and unrun checks are logged as TD-041 to TD-043; the pt_BR text is a draft (TD-044). Camera capture was not built and needs a new story.
**Test Evidence**: `production/qa/evidence/story-029-picture-import-feature/` (screenshots, `real-phone-timing.md`); automated tests waived at qa.level minimal
**Reviewed by**: self, no independent review
