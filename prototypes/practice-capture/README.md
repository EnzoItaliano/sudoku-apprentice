# PROTOTYPE - NOT FOR PRODUCTION

# practice-capture (story 005)

Status: concluded (throwaway verification harness; not shipped).

## Hypothesis
`PracticeSession` (src/features/practice/) can run hearts, solution-based
judging, restart, hints and completion without any UI, and `PracticeScreen`
(src/ui/practice/) shows it legibly at 540x960 with touch-sized targets.

## How to run
Rules check: the former verify_practice.gd checks now live in GdUnit4 (story 016). Run the suite:

    godot --headless -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode

Screenshot (windowed; `--keep` is needed where the compositor forces a wide window):

    godot --path . --windowed --resolution 540x960 res://prototypes/practice-capture/capture.tscn -- \
      --keep --technique=naked_pair --state=start|wrong|hint|solved|complete --out=/abs/path.png

Real mouse events drive the wrong placement, the Hint press and the Next/Finish
press (retried until the expected state shows); the rest of a puzzle is filled
through BoardView's public API.

## Findings
- All the former verify_practice.gd checks pass (now in `tests/integration/practice/`), including a hint for every puzzle of every technique.
- The hint walks the ladder from the easiest step, so on a harder-technique puzzle
  it first names easier steps (e.g. a Hidden Pair hint on an X-Wing puzzle) until
  those are played. Hints ignore the player's pencil eliminations (the session
  only records digits), so an elimination hint stays until the player moves on.
- Screenshots: production/qa/evidence/story-005-practice-mode/.

## Engine-doc check (story 017)
`@export_file`, `@export_dir`, `Callable.call()` and `Callable.bind()` are used by this
harness or the code it exercises. The pinned reference in `docs/engine-reference/godot/`
does not list them (it only covers `signal.connect(callable)`). They are checked by use:
the code parses and runs on the installed Godot 4.7.2 (parse check and the full GdUnit4
suite pass). Not checked against an official 4.7 docs page.
