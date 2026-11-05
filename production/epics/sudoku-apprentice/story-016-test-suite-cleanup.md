# Story 016: Test suite cleanup

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP features 1-7 (test follow-up to the GdUnit4 port: TD-021, TD-022 in docs/tech-debt-register.md)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] The touch-scroll checks (`verify_touch.gd`) and keyboard play / focus checks (`verify_keyboard.gd`) are either ported to GdUnit4 using simulated input events and run in CI, or the reason they cannot run headless is documented and they stay as a documented manual check.
- [ ] The prototype `verify_*.gd` scripts that now duplicate GdUnit4 suites are removed; the ones still needed are listed.
- [ ] The path-screen tests no longer reach into private members (`_names`, `_open_flow`, `_child`); they use public methods, signals or scene-tree lookups (or the needed accessors are added deliberately).
- [ ] The `default_clock` day test checks the local calendar date (the rule chosen in story 012), not only "within 1 day of the UTC day".
- [ ] The practice catalog hint check is split so each puzzle/technique fails on its own with a clear name.
- [ ] The full GdUnit4 suite passes locally with the CI command from the coding standards.
- [ ] TD-021 and TD-022 are marked Resolved in `docs/tech-debt-register.md` (or the remaining part is stated).

---

## Implementation Notes

- Tests must stay deterministic and isolated (see `.claude/rules/test-standards.md`); inject the clock instead of reading the real one.
- Never disable a failing test to get CI green.

---

## Out of Scope

- New gameplay tests (those belong to their feature stories)

---

## Files

- `tests/integration/app/keyboard_play_test.gd` — 6 tests, keyboard play ported from verify_keyboard.gd (new, runs headless in CI)
- `tests/integration/path/skill_path_touch_test.gd` — 5 tests, touch/mouse ported from verify_touch.gd (new; skipped headless, runs windowed)
- `tests/integration/path/skill_path_screen_test.gd` — no private members; uses node_button, %Content and a fixture scene
- `tests/fixtures/lesson_screen_no_data.tscn` — lesson scene with no lesson data, for the failed-start tests (new)
- `tests/integration/progress/progress_store_test.gd` — default_clock test now checks the local calendar day
- `tests/integration/practice/practice_session_catalog_test.gd` — hint check split per technique
- removed: prototypes verify_lessons, verify_practice, verify_save, verify_progress, verify_progress_ui, verify_fail, verify_touch, verify_keyboard (.gd and .uid)
- `prototypes/path-capture/README.md`, `prototypes/progress-save/README.md`, `prototypes/practice-capture/README.md`, `docs/export-notes.md` — point at the GdUnit suites
- `docs/tech-debt-register.md` — TD-022 Resolved, TD-021 narrowed

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Logic
**Required evidence**: the changed suites exist under `tests/` and the full run output is noted in the Completion Notes

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-012-export-and-save-hardening.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 7/7 passing (touch checks run only in a real window, not in headless CI)
**Touch in CI**: mouse and touch events only reach controls in a real window, so `skill_path_touch_test.gd` is skipped under the headless CI command (5 skipped) and passes 5/5 when GdUnit is started windowed. The old `verify_touch.gd` also failed headless. Logged in TD-021.
**Removed**: eight prototype verify scripts (`verify_lessons`, `verify_practice`, `verify_save`, `verify_progress`, `verify_progress_ui`, `verify_fail`, and at close `verify_touch`, `verify_keyboard`) with their `.uid` files, after confirming GdUnit4 suites cover them.
**Deviations**: Out of scope but needed: `progress_store_test.gd` (holds the day test), three prototype READMEs, `docs/export-notes.md`, and the fixture scene `tests/fixtures/lesson_screen_no_data.tscn`.
**Test Evidence**: full suite 248 cases, 0 failures, 5 skipped headless; touch suite 5/5 windowed
**Reviewed by**: self, no independent review
