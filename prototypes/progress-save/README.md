# progress-save (story 007)

Status: concluded (throwaway verification harness; not shipped).

## Hypothesis
`ProgressStore` (src/features/progress/) can save and restore `ProgressState`
(completed lessons/practices, XP, streak, last-played day) as versioned JSON in
`user://`, surviving a real app restart, and a missing or corrupt file starts a
fresh state without a crash. `AppRoot` (src/app/) wires it as the main scene.

## How to run
Headless rules check (prints PASS/FAIL, exit 1 on failure; uses a test save path):

    godot --headless --path . -s res://prototypes/progress-save/verify_save.gd

Screenshots across a real restart (windowed; run the phases as separate processes):

    godot --path . --windowed --resolution 540x960 res://prototypes/progress-save/capture.tscn -- \
      --keep --phase=first|second|corrupt --save=user://progress_capture_test.json --out=/abs/path.png

`first` taps node 1 with a real mouse event (retried), then emits `lesson_completed` /
`practice_completed` on the real child screens instead of playing them; `second`
is a new process that only loads; `corrupt` writes garbage and deletes the test save at the end.

## Findings
- All 33 verify_save.gd checks pass; verify_progress.gd (story 006) still passes 13/13.
- JSON.parse_string logs an engine ERROR on bad input; the store uses JSON.new().parse so corrupt files only produce a push_warning.
- The restored state after a real restart: xp 30, streak 1, node 1 Completed, node 2 Available.
- Screenshots: production/qa/evidence/story-007-local-progress-save/.
