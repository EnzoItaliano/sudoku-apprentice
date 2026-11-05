# Export notes (Web and Android)

`export_presets.cfg` is gitignored, so the exact settings live here. `build/` is gitignored.
Export templates for 4.7.2.stable are installed at `~/.local/share/godot/export_templates/4.7.2.stable`.
The Android SDK/JDK are not installed on the dev machine, so Android was never exported.

## Shared settings

- Non-resource filter (`include_filter`): `*.json`. The data files under `src/data/` are read at
  runtime with `FileAccess`, not as imported resources, so without this filter they are missing
  from the exported pack.
- Export filter: `all_resources`.
- Orientation: project setting `display/window/handheld/orientation=1` (portrait; the editor enum
  is Landscape, Portrait, Reverse Landscape, Reverse Portrait, Sensor Landscape, Sensor Portrait,
  Sensor). Android reads this setting; it needs no preset option.

## Web preset

Editor: Project > Export > Add > Web. Set Export Path `build/web/index.html`, Resources > Filters to
export non-resource files `*.json`, and leave "Thread Support" off (Variant). Thread support off means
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
exclude_filter=""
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
export_path="build/android/sudoku-apprentice.apk"
script_export_mode=2

[preset.1.options]
gradle_build/use_gradle_build=false
package/unique_name="com.example.sudokuapprentice"
package/name="Sudoku Apprentice"
architectures/arm64-v8a=true
screen/immersive_mode=true
```

Export: `godot --headless --path . --export-debug "Android" build/android/sudoku-apprentice.apk`.
The `unique_name` is a placeholder; change it before any real release (out of scope here).

## Save hardening (story 012)

- `ProgressStore.save()` writes `<path>.tmp` then renames. A failed open, failed write or failed
  rename returns false and leaves the previous save file untouched. The orphan `.tmp` is never read
  back: recovering from it was judged not safe (it may be a partial write), so it is left alone.
- Bounds (`ProgressState`): `MAX_XP = 1000000`, `MAX_STREAK = 36500`, `MAX_DAY = 1000000`. A save above
  any of them, or with `last_played_day` more than one day after today, is treated as corrupt and
  the app starts fresh. One day of slack allows for time-zone changes while travelling.
- Day number: `ProgressState.default_clock()` now builds the day from the local calendar date
  (`Time.get_date_dict_from_system(false)` converted with `Time.get_unix_time_from_datetime_dict`)
  instead of unix time plus the time-zone bias. Same value on desktop (checked in `verify_save.gd`),
  and it no longer depends on `Time.get_time_zone_from_system()` being supported on every target. It
  still relies on the platform returning the correct local date; that is checked in the Web build only
  where recorded below.
- Web persistence: `user://` is IndexedDB, flushed asynchronously. A write right before closing the tab
  can be lost; the app saves on every change as mitigation. `NOTIFICATION_APPLICATION_PAUSED` /
  `FOCUS_OUT` are best-effort and unobserved.

## What was verified and what was not

Verified (headless, desktop): `prototypes/progress-save/verify_save.gd` and
`prototypes/path-capture/verify_progress.gd` pass, including failed temp write keeps the old save,
over-bound values rejected, future day rejected. Run with
`godot --headless --path . -s res://prototypes/progress-save/verify_save.gd`.

Not verified by code changes alone: any export, the Web build, Android, orientation lock on a device,
reload persistence, private browsing.

## Verification results (to be filled in)

- Web export command result: TBD
- Web build starts on path screen, data loaded (techniques, lessons, puzzles, practice settings, rewards): TBD
- Web progress survives page reload: TBD
- Web private-browsing behaviour: TBD
- Web local day number correct: TBD
- Android export: not tried (no JDK / Android SDK installed); TBD if that changes
- Portrait lock on device: TBD
