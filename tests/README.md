# Test Infrastructure

**Engine**: Godot 4.7 (4.7.2 installed)
**Test Framework**: GdUnit4 (not installed yet — see "Installing GdUnit4")
**CI**: `.github/workflows/tests.yml`
**Setup date**: 2026-11-05

## Directory Layout

```
tests/
  unit/           # Isolated unit tests (formulas, state machines, logic)
  integration/    # Cross-system and save/load tests
  smoke/          # Critical path test list for /smoke-check gate
```

```
production/qa/
  evidence/       # Screenshot logs and manual test sign-off records
```

> **Manual evidence lives under `production/qa/evidence/`, not `tests/`** — that
> is where every consumer reads it.

## Running Tests

```bash
godot --headless --path . --import
godot --headless -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode
```

Run the import first: a fresh clone has no `.godot/` class cache, and a run
without one exits 1 (`GdUnitCmdTool.gd` did not load, so no test ran).

Exit codes: **0** every test passed, **100** a test failed, **101** all passed
but a test leaked nodes (a warning), **103/104** gdUnit4 could not run, **105** a
test script does not parse. A run that prints `No test cases found` exits 0 —
that is not a pass. The two `ERROR:` lines about `127.0.0.1:0` are expected.

## Test Naming

- **Godot**: file `[system]_[feature]_test.gd`, function `test_[scenario]_[expected]`
  — `progress_save_test.gd` → `test_failed_temp_write_keeps_old_save()`

## Story Type → Test Evidence

| Story Type | Required Evidence | Location |
|---|---|---|
| Logic | Automated unit test — must pass | `tests/unit/[system]/` |
| Integration | Integration test OR playtest doc | `tests/integration/[system]/` |
| Visual/Feel | Screenshot + lead sign-off | `production/qa/evidence/` |
| UI | Retained screenshot of each screen touched | `production/qa/evidence/` |
| Config/Data | Smoke check pass | `production/qa/smoke-*.md` |

## Installing GdUnit4

```
1. Open Godot → Asset Store (AssetLib before Godot 4.7) → search "GdUnit4" → install it
2. Enable the plugin: Project → Project Settings → Plugins → GdUnit4 ✓
3. Restart the editor
4. Verify: res://addons/gdUnit4/bin/GdUnitCmdTool.gd exists (capital U)
```

Use v6.2.2, which was verified on Godot 4.7.2 (v6.2.3 is newer and unverified
here). Commit `addons/gdUnit4/`: the CI workflow runs the committed copy
(`version: installed`).

## Existing checks

The throwaway `verify_*.gd` scripts under `prototypes/` are not GdUnit4 tests and
CI does not run them. Run them with
`godot --headless --path . -s res://prototypes/<dir>/<script>.gd`. Port the ones
worth keeping into `tests/unit/` or `tests/integration/`.

## CI

Tests run automatically on every push to `main` and on every pull request.
A failed test suite blocks merging. Until `addons/gdUnit4/` is committed, the
workflow has no runner and will not pass.
