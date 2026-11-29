# Story 034 checks

**Date**: 2026-11-08
**Tool**: `tools/puzzles/generate_puzzles.gd`, run with `--headless -s` on Godot 4.7.2

## Same seed, same puzzles

The output was saved from the unchanged code first, then compared byte for byte after the change, with `--count=3 --seed=7`.

| Technique | Before (sha256 prefix) | After |
|---|---|---|
| naked_single | 76fc3f18d97d890d | identical |
| hidden_pair | 6ce4ca03ac6647f4 | identical |
| x_wing | 57e25091b35d9342 | identical |

The agent and I each compared the "after" output independently, and both got identical files.

## Bad input

| Case | Message | Exit |
|---|---|---|
| Output file in a missing directory | `output directory does not exist: <path>` (no directory created) | 2 |
| `--out=/proc/x.json` | `cannot write /proc/x.json` | 2 |
| `--out=/proc/version` (existing, read-only) | `cannot write /proc/version` | 2 |
| `--count=abc` | `--count must be a whole number, got 'abc'` | 2 |
| `--seed=1.5` | `--seed must be a whole number, got '1.5'` | 2 |
| `--attempts=x` | `--attempts must be a whole number, got 'x'` | 2 |
| `--count=-3` | `--count must be at least 1, got '-3'` | 2 |
| `--count=0` | `--count must be at least 1, got '0'` | 2 |
| `--attempts=-1` | `--attempts must be at least 1, got '-1'` | 2 |
| `--seed=-5` | none: a negative seed is valid and generates normally | 0 |

The "at least 1" check was added after the engine check pointed out that `is_valid_int()` accepts negative numbers. Before that, `--count=-3` generated nothing and still exited 0. Seed 7 for `naked_single` stayed identical after this change. The other two techniques were compared before it, and the check runs before generation starts.

The `store_string` failure check ("failed writing <path>") was never triggered. On every unwritable path tried, `FileAccess.open` failed first, so that branch is unverified.

## Class name

The generator and its tests now call `SolutionCounter` by class name, the user's decision on TD-028. The tool ran with `-s` without any import step first. The committed `.godot/global_script_class_cache.cfg` still lacks this and 19 other class names. A fresh clone relies on Godot's import step to register them, as the rest of the project already does.
