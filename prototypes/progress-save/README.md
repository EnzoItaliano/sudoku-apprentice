# PROTOTYPE - NOT FOR PRODUCTION

# progress-save (story 007)

Status: concluded (throwaway verification harness; not shipped).

## Hypothesis
`ProgressStore` (src/features/progress/) can save and restore `ProgressState`
(completed lessons/practices, XP, streak, last-played day) as versioned JSON in
`user://`, surviving a real app restart, and a missing or corrupt file starts a
fresh state without a crash. `AppRoot` (src/app/) wires it as the main scene.

## How to run
Rules check: the former verify_save.gd checks now live in GdUnit4 (story 016). Run the suite:

    godot --headless -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode

Screenshots across a real restart (windowed; run the phases as separate processes):

    godot --path . --windowed --resolution 540x960 res://prototypes/progress-save/capture.tscn -- \
      --keep --phase=first|second|corrupt --save=user://progress_capture_test.json --out=/abs/path.png

`first` taps node 1 with a real mouse event (retried), then emits `lesson_completed` /
`practice_completed` on the real child screens instead of playing them; `second`
is a new process that only loads; `corrupt` writes garbage and deletes the test save at the end.

## Findings
- All 33 former verify_save.gd checks pass (now in `tests/integration/progress/progress_store_test.gd`).
- JSON.parse_string logs an engine ERROR on bad input; the store uses JSON.new().parse so corrupt files only produce a push_warning.
- The restored state after a real restart: xp 30, streak 1, node 1 Completed, node 2 Available.
- Screenshots: production/qa/evidence/story-007-local-progress-save/.

## Engine-doc check (story 017)
`Callable.call()` and `Callable.is_valid()` are used for the injected clock. The pinned
reference in `docs/engine-reference/godot/` does not list them. They are checked by use:
the code parses and runs on the installed Godot 4.7.2 (parse check and the full GdUnit4
suite pass). Not checked against an official 4.7 docs page.
