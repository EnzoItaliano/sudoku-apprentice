# Drill states

One JSON file per technique, read by `DrillSession.load_drills`
(`src/features/practice/drill_session.gd`). Story 040: after a lesson the
player gets short "find the technique" drills instead of full puzzles.

Each drill is a board frozen partway through a puzzle of the pool in
`src/data/puzzles/`, at a point where the file's technique is the next logical
step: `TechniqueDetector.next_step` limited to that technique's level returns
it, so nothing simpler applies.

```json
{"technique": "x_wing", "drills": [
	{"id": "x_wing-001-s31", "source": "x_wing-001", "values": "4.3768...", "candidates": ["", "59", ...]}]}
```

- `values`: 81 characters, row by row, `.` for an empty cell.
- `candidates`: 81 strings, the candidate digits left in each cell after the
  earlier steps' eliminations (ascending; `""` for a filled cell).
- `source`: the pool puzzle the state comes from. `sNN` in the id is the number
  of steps applied before the state.

## How they were made

Run 2026-11-27, Godot 4.7.2, headless, one process for all techniques:

```sh
godot --headless --path . -s res://tools/puzzles/extract_drills.gd -- --per-puzzle=3
```

The tool (`tools/puzzles/extract_drills.gd`) walks each puzzle of the
technique's own pool file, keeps at most 3 states per puzzle spread over the
walk (early, middle, late), and drops exact duplicates. No randomness: the same
pool gives the same files. The output was written here unchanged.

| Technique | Drills | Source puzzles |
|---|---|---|
| naked_single | 60 | 20 |
| hidden_single | 59 | 20 |
| naked_pair | 27 | 20 |
| hidden_pair | 31 | 20 |
| pointing_pair | 33 | 20 |
| naked_triple | 21 | 20 |
| x_wing | 20 | 20 |
| xy_wing | 25 | 20 |
| swordfish | 20 | 20 |
| simple_chains | 27 | 20 |

X-Wing and Swordfish puzzles reach their technique once per walk, so those
files hold one state per puzzle. Rerun the tool after changing the puzzle pool
or the detector.

## Checks

`tests/unit/practice/drill_data_test.gd`: every technique has a file with at
least 5 valid states, and in every state the file's technique is the next step.
