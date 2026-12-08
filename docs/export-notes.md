# Export notes (Web and Android)

`export_presets.cfg` is gitignored, so the exact settings live here. `build/` is gitignored.
Export templates for 4.7.2.stable are installed at `~/.local/share/godot/export_templates/4.7.2.stable`.
The Android SDK/JDK are not installed on the dev machine, so Android was never exported.

## Shared settings

- Non-resource filter (`include_filter`): `*.json`. The data files under `src/data/` are read at
  runtime with `FileAccess`, not as imported resources, so without this filter they are missing
  from the exported pack.
- Export filter: `all_resources`.
- Exclude filter (`exclude_filter`):
  `addons/*, tests/*, prototypes/*, reports/*, build/*, docs/*, production/*, design/*`.
  **Required**, not only a size saving: without `addons/*` the export aborts (see "Exit 134" below).
- Orientation: project setting `display/window/handheld/orientation=1` (portrait; the editor enum
  is Landscape, Portrait, Reverse Landscape, Reverse Portrait, Sensor Landscape, Sensor Portrait,
  Sensor). Android reads this setting; it needs no preset option.

## Web preset

Editor: Project > Export > Add > Web. Set Export Path `build/web/index.html`, Resources > Filters to
export non-resource files `*.json`, the exclude filter above, and leave "Thread Support" off (Variant). Thread support off means
no SharedArrayBuffer, so the page does NOT need cross-origin isolation headers (COOP/COEP) and any
plain static server works. Turn it on only if audio/threads need it, and then the server must send
`Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: require-corp`.

Or write `export_presets.cfg` with this preset (a ready copy exists locally):

```
[preset.0]
name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter="*.json"
exclude_filter="addons/*, tests/*, prototypes/*, reports/*, build/*, docs/*, production/*, design/*"
export_path="build/web/index.html"
script_export_mode=2

[preset.0.options]
variant/extensions_support=false
variant/thread_support=false
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
```

Export: `mkdir -p build/web && godot --headless --path . --export-debug "Web" build/web/index.html`
(Godot: `/home/enzoitaliano/Documentos/Godot/Godot_v4.7.2-stable_linux.x86_64`).

Run: browsers refuse `.wasm`/`.pck` over `file://`; serve it:
`cd build/web && python3 -m http.server 8060`, then open `http://localhost:8060/index.html`.

## Exit 134 at the end of a Web export (TD-023)

**Symptom**: the export writes all its files, then Godot 4.7.2 aborts with a core dump (exit 134).

**Cause**: the preset let `addons/gdUnit4` into the pack. Converting some of the addon's scenes
(`GdUnitServer.tscn`, `GdUnitConsole.tscn` and `GdUnitInspector.tscn` each do it on their own)
leaves the engine in a state where its shutdown segfaults: SIGSEGV in `pthread_mutex_lock` on a
member of a null object, which Godot's crash handler turns into the SIGABRT. The files are written
before that. A project holding nothing but one empty scene and the addon reproduces it, so the
game's own code is not involved. Which engine object is null is unknown (the official binary has no
symbols).

**Why it seemed to come and go**: Godot caches converted files in `.godot/exported/`. The first
export converts them and aborts; the next one reuses the cache and exits 0. A CI runner starts with
no cache, so it would abort every time. Running `--import` first does not help.

**Fix**: the `exclude_filter` above. No special handling of the exit code is needed, so a CI step can
run the export command as is and fail on any non-zero exit. Do not ignore exit 134 there: with the
filter in place it means something new. `export_presets.cfg` is gitignored, so a CI step has to write
it (with the filter) first.

Evidence: `production/qa/evidence/story-035-test-and-export-reliability/web-export.txt`.

## Android preset

Needs a JDK, the Android SDK and the editor settings paths (Editor Settings > Export > Android), plus a
debug keystore. Preset (name `Android`, export path `build/android/sudoku-apprentice.apk`,
`include_filter="*.json"`):

```
[preset.1]
name="Android"
platform="Android"
runnable=true
export_filter="all_resources"
include_filter="*.json"
exclude_filter="addons/*, tests/*, prototypes/*, reports/*, build/*, docs/*, production/*, design/*"
export_path="build/android/sudoku-apprentice.apk"
script_export_mode=2

[preset.1.options]
gradle_build/use_gradle_build=false
package/unique_name="com.example.sudokuapprentice"
package/name="Sudoku Apprentice"
architectures/arm64-v8a=true
screen/immersive_mode=true
permissions/camera=true
launcher_icons/main_192x192="res://assets/icon/android_main_192.png"
launcher_icons/adaptive_foreground_432x432="res://assets/icon/android_adaptive_foreground_432.png"
launcher_icons/adaptive_background_432x432="res://assets/icon/android_adaptive_background_432.png"
launcher_icons/adaptive_monochrome_432x432="res://assets/icon/android_adaptive_monochrome_432.png"
```

Camera (story 039): `permissions/camera=true` is needed for "Take a photo". The app asks for it only
when the player chooses the camera.

Icons (story 038): the project icon is `application/config/icon`, which also becomes the Web favicon.
Sources are the SVG files in `assets/icon/source/`; render with `rsvg-convert -w N -h N`. Keep the
adaptive foreground inside the middle of the canvas, because launchers cut it to their own shape.

Export: `godot --headless --path . --export-debug "Android" build/android/sudoku-apprentice.apk`.
The `unique_name` is a placeholder; change it before any real release (out of scope here).

## Real phone and phone browser (story 036, 2026-12-06)

Checked on a real phone (model 2506BPN68G, Android 17, Mali-G925), with unlock-all off. These
results supersede the "emulator only" and "Firefox only" limits recorded further down.

- HOME and resume, Back, and a force-stop lose no progress; pack and daily solves survive a restart.
- The app stays in portrait with auto-rotate on, and renders with no shader error (the emulator's
  software GPU limit does not apply to this phone).
- A signed release APK installs and runs (see `docs/android-setup.md`).
- The Web build works and keeps progress across a reload in Brave 1.100.62 on the phone, served over
  USB with `adb reverse tcp:8060 tcp:8060`.

Details: `production/qa/evidence/story-036-real-device-checks/results.md`.

## Save hardening (story 012)

- `ProgressStore.save()` writes `<path>.tmp` then renames. A failed open, failed write or failed
  rename returns false and leaves the previous save file untouched. The orphan `.tmp` is never read
  back: recovering from it was judged not safe (it may be a partial write), so it is left alone.
- Bounds (`ProgressState`): `MAX_XP = 1000000`, `MAX_STREAK = 36500`, `MAX_DAY = 1000000`. A save above
  any of them, or with `last_played_day` more than one day after today, is treated as corrupt and
  the app starts fresh. One day of slack allows for time-zone changes while travelling.
- Day number: `ProgressState.default_clock()` now builds the day from the local calendar date
  (`Time.get_date_dict_from_system(false)` converted with `Time.get_unix_time_from_datetime_dict`)
  instead of unix time plus the time-zone bias. Same value on desktop (checked in `tests/integration/progress/progress_store_test.gd`),
  and it no longer depends on `Time.get_time_zone_from_system()` being supported on every target. It
  still relies on the platform returning the correct local date; that is checked in the Web build only
  where recorded below.
- Web persistence: `user://` is IndexedDB, flushed asynchronously. A write right before closing the tab
  can be lost; the app saves on every change as mitigation. `NOTIFICATION_APPLICATION_PAUSED` /
  `FOCUS_OUT` are best-effort and unobserved.

## What was verified and what was not

Verified (headless, desktop): the GdUnit4 suites `tests/integration/progress/progress_store_test.gd` and
`tests/unit/progress/` pass, including failed temp write keeps the old save, over-bound values
rejected, future day rejected (they replaced the old `verify_save.gd` / `verify_progress.gd` scripts in
story 016). Run the whole suite with the CI command in `.claude/docs/coding-standards.md`.

Not verified by code changes alone: any export, the Web build, Android, orientation lock on a device,
reload persistence, private browsing.

## Verification results

Checked 2026-11-05 on Linux with Firefox 159 (headless, driven through Marionette) against a
local `python3 -m http.server`. Screenshots: `production/qa/evidence/story-017-prototype-docs-and-web-evidence/`.
Firefox only: no Chrome, Safari or phone browser was tried.

- Web export command: `godot --headless --path . --export-debug "Web" build/web/index.html` wrote
  `index.pck` and `index.wasm`; the Godot process then aborted with a core dump (exit 134) at
  shutdown, after packing finished. The files were written and the build ran. Explained and fixed
  later: see "Exit 134 at the end of a Web export" above.
- Web build starts on the path screen, data loaded: the pack holds all 23 data files (techniques,
  practice, rewards, 10 lessons, 10 puzzles); the build opened on the path screen with all ten
  techniques listed and XP 0 / Streak 0 (`01-web-start.png`). Practice settings and rewards were
  only seen indirectly: practice opened after the lesson, and the lesson awarded 10 XP.
- Lesson played by keyboard in the browser: Naked Single guided move, Finish, then back to the path
  showed XP 10 / Streak 1 (`02`-`05` normal run).
- Web progress survives a page reload: after the reload the path still showed XP 10 / Streak 1
  (`06-web-normal-after-reload.png`). It also survived closing and reopening the browser on the
  same profile (`08-web-normal-after-browser-restart.png`).
- Web private browsing: with Firefox set to always-private, the build starts, plays and saves
  without errors; progress survives a page reload inside the same private session (`06-web-private-after-reload.png`)
  and is gone after the browser restarts, XP 0 / Streak 0 (`08-web-private-after-browser-restart.png`).
  That is the browser discarding private data, not a bug. Other browsers' private modes were not tried.
  (A first "private" run was discarded: the `-private` flag was ignored in headless mode and the
  progress persisted, so it was not private.)
- Web local day number: indirect only. A first lesson gave Streak 1, so the day number was
  accepted as valid; its exact value was not read. This machine's time zone is UTC (WET), so a
  zone far from UTC was not tried.
- Android export (story 018, 2026-11-05): `godot --headless --path . --export-debug "Android" build/android/sudoku-apprentice.apk`
  exits 0; the APK (28 MB, arm64-v8a) is aligned and signed (apksigner: v2 and v3 verify). Its manifest
  has package `io.github.enzoitaliano.sudokuapprentice`, portrait orientation (`screenOrientation=1`),
  targetSdk 36 and no permissions. It holds all 23 data files. The export prints
  "ERROR: No project icon specified" and still finishes: the app has no launcher icon of its own.
- Tried on an **emulator only** (Android 35, x86_64, Google APIs, run with the host GPU), never on a real
  phone. A separate emulator build also needed `architectures/x86_64` on (the shipping preset stays
  arm64 only). Results in `production/qa/evidence/story-018-android-export-and-lifecycle-check/`:
  - Starts in portrait on the path screen with all ten techniques; data loaded (`01`).
  - A keyboard-driven lesson gives XP 10 / Streak 1 and writes `files/progress.json` on the device (`02`-`04`).
  - The saved local day is 20762, which is 2026-11-05 (emulator time zone UTC; other zones not tried).
  - After `am force-stop` and a relaunch (new process) the path still shows XP 10 / Streak 1 (`05`).
  - Pause: pressing HOME rewrote the save (file time 15:09:33 -> 15:10:43), so the pause or focus-out
    handler runs and saves. Resuming did not save.
  - Back button: closed the app (process gone) without a save. Nothing was lost in that test because
    the state had not changed since the last save, and every change already saves.
  - Focus-out alone (without a pause) could not be produced on the emulator; the notification shade and the
    overview screen both paused the app instead. Close-request was not observed separately.
- Portrait lock: the manifest sets it and the running app was portrait (`requestedOrientation=PORTRAIT`).
  Rotating a real device was not tried.

### Export settings found while doing this (local `export_presets.cfg`, which is gitignored)

- **Exclude filter on both presets**: `addons/*, tests/*, prototypes/*, reports/*, build/*, docs/*,
  production/*, design/*`. Without it the Android APK shipped the gdUnit4 addon (496 files), `tests`,
  `prototypes`, `reports` and even the previous `build` output. The Web pack was shrunk the same way
  (about 2 MB to 133 KB) and still starts (`06-web-start-after-exclude-filter.png`).
- **Mobile renderer**: `project.godot` now sets `renderer/rendering_method.mobile="gl_compatibility"`.
  Before, Android used the Vulkan mobile renderer (the project only set the desktop one), which showed a
  black screen on the emulator.
- **ETC2/ASTC import** must be on for Android (`textures/vram_compression/import_etc2_astc=true`).
- **Emulator GPU**: with the software renderer (SwiftShader) the canvas shader fails to link
  ("active uniforms exceed GL_MAX_FRAGMENT_UNIFORM_VECTORS (261)") and the screen stays grey. The host GPU
  (`-gpu host`) works. Real phones were not tried, so this is not known to affect them.
