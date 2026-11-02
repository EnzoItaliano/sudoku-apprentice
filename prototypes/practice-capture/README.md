# practice-capture (story 005)

Status: concluded (throwaway verification harness; not shipped).

## Hypothesis
`PracticeSession` (src/features/practice/) can run hearts, solution-based
judging, restart, hints and completion without any UI, and `PracticeScreen`
(src/ui/practice/) shows it legibly at 540x960 with touch-sized targets.

## How to run
Headless rules check (prints PASS/FAIL, exit 1 on failure):

    godot --headless --path . -s res://prototypes/practice-capture/verify_practice.gd

Screenshot (windowed; `--keep` is needed where the compositor forces a wide window):

    godot --path . --windowed --resolution 540x960 res://prototypes/practice-capture/capture.tscn -- \
      --keep --technique=naked_pair --state=start|wrong|hint|solved|complete --out=/abs/path.png

Real mouse events drive the wrong placement, the Hint press and the Next/Finish
press (retried until the expected state shows); the rest of a puzzle is filled
through BoardView's public API.

## Findings
- All verify_practice.gd checks pass, including a hint for every puzzle of every technique.
- The hint walks the ladder from the easiest step, so on a harder-technique puzzle
  it first names easier steps (e.g. a Hidden Pair hint on an X-Wing puzzle) until
  those are played. Hints ignore the player's pencil eliminations (the session
  only records digits), so an elimination hint stays until the player moves on.
- Screenshots: production/qa/evidence/story-005-practice-mode/.
