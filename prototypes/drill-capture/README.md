# PROTOTYPE - NOT FOR PRODUCTION

# drill-capture (story 040)

Status: concluded (throwaway verification harness; not shipped).

## Hypothesis
`DrillScreen` (src/ui/practice/) shows every drill phase legibly at 540x960:
move-only drills, pattern selection, wrong confirm, eliminations, hints,
out-of-hearts restart and session complete.

## How to run

    godot --path . --windowed --resolution 540x960 res://prototypes/drill-capture/capture.tscn -- \
      --keep --technique=x_wing --state=start|wrong_move|selecting|wrong_confirm|full_selection|eliminate|eliminate_hint|drill_done|restart|complete \
      --out=/abs/path.png [--locale=pt_BR]

The harness drives the screen through its own handlers (the same calls the
board's signals make) and finds the answer with `TechniqueDetector.find_all`.

## Findings
- Screenshots: production/qa/evidence/story-040-spot-the-technique-drills/.
