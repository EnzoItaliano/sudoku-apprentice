# Daily drills

The drills of the daily drill challenge (story 048), read by `DailyDrill`
(`src/features/daily/daily_drill.gd`). Same file format as `src/data/drills/`
(see its README), one file per technique, only for the techniques the daily
drill uses (level 5 and up, `daily_drill_min_level` in `practice.json`).

They are a separate set on purpose: every drill here comes from a puzzle that
is in neither the lesson puzzle pool (`src/data/puzzles/`) nor the lesson
drills, so a player never meets a lesson drill as the daily one. A test
(`daily_drill_test.gd`) checks this.

`source_puzzles/` holds the puzzles the drills were cut from (pool format),
numbered from `-021` on, one file per technique.

| Technique | Source puzzles | Drills |
|---|---|---|
| pointing_pair | 50 | 74 |
| naked_triple | 61 | 62 |
| x_wing | 57 | 63 |
| xy_wing | 57 | 63 |
| swordfish | 62 | 62 |
| simple_chains | 55 | 63 |

387 drills in all. A technique comes up every 6 days, which is 61 times in a
year, and each has at least 62 drills, so no drill repeats within a year.

## How they were made

Godot 4.7.2, headless, 2026-12-19. Puzzles with the generator, one process per
technique and seed (seeds 2 to 10), on separate CPU cores; the library to reject
duplicates from was the lesson pool plus the puzzles already made:

```sh
godot --headless --path . -s res://tools/puzzles/generate_puzzles.gd -- \
    --technique=<id> --count=10 --seed=<n> --attempts=40000 --library=<dir> --out=<file>
```

Swordfish and naked_triple are the slow ones (about 15 minutes per 10 puzzles
on one core); the rest take under a minute. Then the drills, 2 states per puzzle:

```sh
godot --headless --path . -s res://tools/puzzles/extract_drills.gd -- --technique=<id> \
    --per-puzzle=2 --library=res://src/data/daily_drills/source_puzzles/ \
    --out-dir=res://src/data/daily_drills/
```

To add more: generate puzzles with a new seed against a library made of the lesson
pool plus `source_puzzles/` (so they are numbered on and not repeated), append them to
`source_puzzles/<id>.json`, and run the extraction again.
