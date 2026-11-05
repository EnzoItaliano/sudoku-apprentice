# PROTOTYPE - NOT FOR PRODUCTION

# board-capture (story 003)

Status: concluded (throwaway screenshot harness; not shipped).

## Hypothesis
`BoardView` (src/ui/board/) shows a 9x9 board with pencil-mark candidates, selection
and pattern highlights legibly at 540x960, with touch-sized cells and digit pad.

## How to run
Screenshot (windowed), arguments after `--`:

    godot --path . --windowed --resolution 540x960 res://prototypes/board-capture/capture.tscn -- --state=board --out=/abs/path.png

`--state` is one of `board`, `selected`, `notes`, `highlight`.

## Findings
- The board, candidates, selection and highlights were captured and reviewed in the
  story 003 screenshots (`production/qa/evidence/story-003-board-with-candidates/`).
- Cell and pad touch targets stay at or above the 48 px minimum.

## Engine-doc check (story 017)
`@export_file`, `@export_dir`, `Callable.call()` and `Callable.bind()` are used by this
harness or the code it exercises. The pinned reference in `docs/engine-reference/godot/`
does not list them (it only covers `signal.connect(callable)`). They are checked by use:
the code parses and runs on the installed Godot 4.7.2 (parse check and the full GdUnit4
suite pass). Not checked against an official 4.7 docs page.
