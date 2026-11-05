# PROTOTYPE - NOT FOR PRODUCTION

# path-capture (story 006)

Status: concluded (throwaway verification harness; not shipped).

## Hypothesis
`ProgressState` (src/features/progress/) applies the unlock rule from the ordered
technique ladder in techniques.json, and `SkillPathScreen` (src/ui/path/) shows
it legibly at 540x960 with touch-sized nodes, and runs lesson -> practice ->
back to the path with the next technique unlocked.

## How to run
Rules check: the former verify_progress.gd, verify_progress_ui.gd and verify_fail.gd checks now live in GdUnit4 (story 016). Run the suite:

    godot --headless -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode

Screenshot (windowed; `--keep` is needed where the compositor forces a wide window):

    godot --path . --windowed --resolution 540x960 res://prototypes/path-capture/capture.tscn -- \
      --keep --state=fresh|progress|locked|lesson|unlocked --out=/abs/path.png

Taps are real mouse events retried until the expected state shows. In `unlocked`
the lesson and practice are not played: lesson_completed / practice_completed
are emitted on the child screens. `lesson` also taps Back and checks progress is unchanged.

## Findings
- All the former verify_progress.gd checks pass (now in `tests/unit/progress/`). Marks on locked or unknown techniques are rejected.
- Lesson and practice fit the ~904 px area under the 56 px header; smallest board cell stays >= 48 px.
- Status is shown as text plus colour (no glyphs). Screenshots: production/qa/evidence/story-006-skill-path-and-unlocks/.

## Engine-doc check (story 017)
`@export_file`, `@export_dir`, `Callable.call()` and `Callable.bind()` are used by this
harness or the code it exercises. The pinned reference in `docs/engine-reference/godot/`
does not list them (it only covers `signal.connect(callable)`). They are checked by use:
the code parses and runs on the installed Godot 4.7.2 (parse check and the full GdUnit4
suite pass). Not checked against an official 4.7 docs page.
