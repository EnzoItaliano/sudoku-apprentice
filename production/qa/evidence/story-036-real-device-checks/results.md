# Story 036: real-device check results

2026-12-06. Phone: model 2506BPN68G, Android 17, over USB. Godot 4.7.2. Builds were made from a
temporary copy of commit f374cc7 with `unlock_all_for_testing` off. Taps were done by the user;
screenshots, restarts and save-file reads were done over adb.

| Check | Result | Evidence |
|---|---|---|
| HOME and resume, Back, restart lose no progress (TD-016) | Pass. User: HOME kept the place and Back behaved. After `am force-stop` and relaunch the save was identical (XP 30, streak 1). | `01`, `02`, `03` |
| Another web browser (TD-016) | Pass in Brave 1.100.62 on the phone: the web build loaded, lesson 1 and drills played, XP 30 survived a page reload. | `07`, `08` |
| Portrait and rendering (TD-018) | Pass. User, with auto-rotate on: the app did not rotate, and nothing looked wrong on the five tabs and a lesson. Mali-G925, OpenGL ES 3.2; no shader or engine error in the app's log, including the first launch of the fresh release install. | `01`, `09` |
| Release key and signed release APK (TD-018) | Pass. `apksigner` shows `CN=Sudoku Apprentice` (SHA-256 `e23cdd4c4cf0d1a37ed80f64326ce3657319ca4a0a05117a26cec6d07daa99ee`), the package is not debuggable, it installed and launched. | `09` |
| Pack completion message with unlock-all off (TD-031) | Pass. | `05` |
| Pack puzzle and daily solves survive a restart (TD-031) | Pass. A full pack puzzle solved by the user was still recorded (20 of 20) after a restart. The daily challenge stayed done (XP 30 to 45) after a restart. | `04`, `06` |

## How the checks were set up

- The pack was seeded to 19 of 20 solved by writing `files/progress.json` (debug build).
- For the completion message and the daily challenge, a test build replaced every puzzle in the
  `naked_single` and `hidden_single` packs with its solution minus the last cell. Only the data
  differed; the code that records and shows progress was the shipped code.
- The release install replaced the debug app (agreed with the user). The phone had no save file
  before this story.

## Not covered

- Progress persistence was not repeated on the release build.
- Safari and Firefox on a phone were not tried.
