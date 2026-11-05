# PROTOTYPE - NOT FOR PRODUCTION

# lesson-capture (story 004)

Status: concluded (throwaway harness; not shipped).

## Hypothesis
`LessonScreen` (src/ui/lesson/) can teach each technique on a hand-built board
(explain, highlighted pattern, guided move), and the ten lesson files can be derived
from the shipped puzzles so every lesson agrees with the real `TechniqueDetector`.

## How to run
Screenshot (windowed), arguments after `--`:

    godot --path . --windowed --resolution 540x960 res://prototypes/lesson-capture/capture.tscn -- --lesson=naked_single --state=explain --out=/abs/path.png

`--state` is one of `explain`, `pattern`, `prompt`, `wrong`, `done`.

Lesson generator (rewrites `src/data/lessons/*.json`; dry run unless `--write`):

    godot --headless --path . -s res://prototypes/lesson-capture/gen_lessons.gd -- [--write]

The lesson data checks that used to live here (`verify_lessons.gd`) are now in
`tests/integration/lesson/lesson_data_test.gd` (story 016).

## Findings
- All ten lessons are generated from shipped puzzles and agree with the detector
  (checked by the GdUnit4 lesson data suite).

## Engine-doc check (story 017)
`@export_file`, `@export_dir`, `Callable.call()` and `Callable.bind()` are used by this
harness or the code it exercises. The pinned reference in `docs/engine-reference/godot/`
does not list them (it only covers `signal.connect(callable)`). They are checked by use:
the code parses and runs on the installed Godot 4.7.2 (parse check and the full GdUnit4
suite pass). Not checked against an official 4.7 docs page.
