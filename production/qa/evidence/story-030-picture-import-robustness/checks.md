# Story 030 checks

**Date**: 2026-11-06
**Device**: Android 15 emulator (AVD `sudoku_test`, x86_64), debug build of the story's code, unless a row says otherwise.
**Test pictures**: made from `prototypes/picture-import/samples/clean-01.png`, so no personal photo. None are kept in the repository.

## Results

| Criterion | Result | What was seen |
|---|---|---|
| Freeing during a read stops the worker (TD-041) | Done, desktop | Eight `queue_free` runs on a 2304x4096 photo. The frame blocked 7 to 168 ms, against 493 ms for a full read. The wait is now one stage at most. Not timed on a phone, and the first template build is the slowest stage. |
| Late native pick starts no read (TD-041) | Done, desktop | Calling the picker callback with an old generation started no read and sent no signal. **Real late pick, user, 2026-11-06, Linux desktop:** with the native dialog open, the main window stayed usable. The user clicked Back and then chose a picture. The window did not freeze and no read appeared to start. This was seen on screen only, with no log. |
| Template count on a real phone, and the decision (TD-042) | Done: keep system fonts (user, 2026-11-06) | The Xiaomi (2506BPN68G, Android 16) builds 72 (`GlyphTemplates: 72 templates built` in its log), the same as the emulator and desktop. |
| Native picker and `FileDialog` used (TD-043) | **Partly** | The Android native picker opened and read files. The user read a picture with the desktop native dialog, reaching the correction step, and a pick made after Cancel in the game window started no read. `FileDialog`: opened and read by script, see Fallback below. |
| No-grid message on phone or emulator (TD-043) | Done | `android-emulator-no-grid.png`, picked through the system picker. |
| Android picker-failed path (TD-043) | Done, as reworded | Message seen in a forced build. The real failure closes the app: accepted by the user as a known engine limit (TD-045). See below. |
| Keyboard end to end (TD-043) | Done, user report | The user reports that the keyboard works in the import view. Gamepad dropped: the user decided on 2026-11-06 that this app doesn't need a controller. |
| WebP and EXIF rotation (TD-043) | Done, as reworded | The WebP and the made EXIF files read correctly. The phone's sideways photo came out upright. No camera-rotated file was read, and the user accepted that. The sideways-picture risk is TD-046. See below. |
| No network during a read (TD-043) | Done, as reworded | Per-app packet count with a passing control, accepted by the user in place of a packet capture. See below. |
| Correction-step image recaptured (TD-043) | Done | `../story-029-picture-import-feature/android-emulator-correction-step.png` shows the clear-digit hint and a sample picture, no personal photo. |

## Fallback `FileDialog`

`DBUS_SESSION_BUS_ADDRESS=/dev/null` does turn the native dialog off: `FEATURE_NATIVE_DIALOG_FILE` reads true normally and false with it, on the desktop's X11 driver.

A script opened the importer's in-engine dialog in a real window (`desktop-filedialog-open.png`), set the file and pressed the dialog's own Open button. `read_finished` came back with the expected puzzle for `clean-01.png`. The script called the importer's dialog method directly and did not click with a mouse.

The user also ran the game with that setting and saw nothing unusual. Which dialog appeared on that run was not established.

## Picker-failed path

With the system document app disabled (`pm disable-user com.google.android.documentsui`), `OPEN_DOCUMENT` returned `result code=-91`. Godot's Android layer then shut the app down: `Force quitting Godot instance`, then `SIG: 9`. The crash buffer stayed empty. Seen twice. The player sees the app close, and no message appears.

`PictureImporter.pick()` only sends `picker_failed` when `file_dialog_show` returns an error, and this route never returned to the script. So the message was not reached by a real failure.

`android-emulator-picker-failed-FORCED.png` shows the message on Android from a temporary build that sent the signal directly. That shows the screen's text and layout only, not the route. The temporary edit was removed afterwards.

## WebP and EXIF

Read on desktop against the expected puzzle:

| File | Puzzle matches |
|---|---|
| `test-real.webp` | yes |
| JPEG with pixels turned, EXIF orientation 3 | yes |
| JPEG with pixels turned, EXIF orientation 6 | yes |
| JPEG with pixels turned, EXIF orientation 8 | yes |
| Control: the orientation 6 pixels with the tag stripped | no, as expected |

All four were also read on the emulator through the picker, and came out upright.

These files were made for the test: the WebP by conversion, and the EXIF tags written by hand. They are not photos a camera rotated. All eight photos in `samples/photos/` report orientation 0.

**Real phone, 2026-11-06.** The user read a photo taken with the phone held sideways on the Xiaomi, using `build/android/sudoku-apprentice-story030.apk`, and reports that it came out upright. The app's log shows no errors.

The four newest camera files (including the two taken just before that read) are all 2304x4096 with orientation 0, read from their first 200 KB on the phone and not kept. Which file the user chose was not recorded. If it was one of these, the read used no EXIF rotation, so it does not exercise that code. A value of 0 is not a valid EXIF orientation and is treated as no rotation.

The control above shows that a sideways picture with no tag gives a wrong puzzle rather than a failure message, so a sideways page photographed with no usable tag could read wrongly.

## Network

| Check | Result |
|---|---|
| Permissions declared by the emulator and phone APKs (`aapt2 dump permissions`) | none, so no `INTERNET` |
| Opening a socket as the app's UID (`su 10209,3003 ping`) | `socket: Operation not permitted` |
| Packets sent by the app's UID during a read (`iptables` owner counter, IPv4 and IPv6) | 0 |
| Same kind of counter on the shell UID during a 3-packet ping (control) | 3 |
| Sockets owned by the app's UID after the read | 0 |

The log's `GlyphTemplates: 72 templates built` line, from the first digit read of that run, confirms a read ran inside the counted run.

**A packet capture was tried and is not valid here.** Both emulator routes failed their control: `network capture start` recorded 0 packets during a ping that succeeded, and `-tcpdump` stopped recording before the read and never held the control ping. Their empty results prove nothing and are not used. The image has no `tcpdump` binary.

## Build notes

- `export/android/java_sdk_path` is empty in the editor settings, so the APKs were exported with a temporary copy of the settings holding `~/Android/jdk-17`. The real settings were not changed.
- The x86_64 builds used a temporary change to the gitignored `export_presets.cfg`, then restored.
- `build/android/sudoku-apprentice-story030.apk` is the arm64 debug build for the phone check, sha256 `c8397d44ca85a7fd0d287a4ee50456f027a15a00056d729bc73e239946152529`. It has everything unlocked, from the local `unlock_all_for_testing = true`.
- On the emulator, a `pm enable` did not survive `emu kill` until `sync` was run. The document app is enabled, confirmed after a reboot.
