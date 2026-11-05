# PROTOTYPE - NOT FOR PRODUCTION

# gamepad-capture (story 015)

Status: concluded (throwaway harness; not shipped).

## Hypothesis
A lesson and a practice puzzle can be played to the end with gamepad input only
(D-pad, A, B, shoulder buttons, X), with focus always visible.

## How to run
Windowed, arguments after `--` (it uses simulated joypad events, not a real controller):

    godot --path . --windowed --resolution 540x960 res://prototypes/gamepad-capture/capture.tscn -- --out=/abs/dir

## Findings
- With simulated events, the lesson placed the right digit and puzzle 1 was solved with
  all hearts left; B returned to the path. Screenshots are in
  `production/qa/evidence/story-015-gamepad-support/`.
- `ui_accept` had no joypad binding in this project until story 015 added the A button.
- Never tried with a real controller (TD-010).

## Engine-doc check (story 017)
`@export_file`, `@export_dir`, `Callable.call()` and `Callable.bind()` are used by this
harness or the code it exercises. The pinned reference in `docs/engine-reference/godot/`
does not list them (it only covers `signal.connect(callable)`). They are checked by use:
the code parses and runs on the installed Godot 4.7.2 (parse check and the full GdUnit4
suite pass). Not checked against an official 4.7 docs page.
