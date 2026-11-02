# path-capture (story 006)

Status: concluded (throwaway verification harness; not shipped).

## Hypothesis
`ProgressState` (src/features/progress/) applies the unlock rule from the ordered
technique ladder in techniques.json, and `SkillPathScreen` (src/ui/path/) shows
it legibly at 540x960 with touch-sized nodes, and runs lesson -> practice ->
back to the path with the next technique unlocked.

## How to run
Headless rules check (prints PASS/FAIL, exit 1 on failure):

    godot --headless --path . -s res://prototypes/path-capture/verify_progress.gd

Screenshot (windowed; `--keep` is needed where the compositor forces a wide window):

    godot --path . --windowed --resolution 540x960 res://prototypes/path-capture/capture.tscn -- \
      --keep --state=fresh|progress|locked|lesson|unlocked --out=/abs/path.png

Taps are real mouse events retried until the expected state shows. In `unlocked`
the lesson and practice are not played: lesson_completed / practice_completed
are emitted on the child screens. `lesson` also taps Back and checks progress is unchanged.

## Findings
- All verify_progress.gd checks pass. Marks on locked or unknown techniques are rejected.
- Lesson and practice fit the ~904 px area under the 56 px header; smallest board cell stays >= 48 px.
- Status is shown as text plus colour (no glyphs). Screenshots: production/qa/evidence/story-006-skill-path-and-unlocks/.
