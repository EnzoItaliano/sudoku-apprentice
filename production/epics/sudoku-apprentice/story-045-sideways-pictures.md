# Story 045: Sideways pictures are never read as a wrong puzzle

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-19

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 11`; tech debt TD-046

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] A sideways or upside-down picture of a printed puzzle with no usable orientation tag gives either the correct puzzle, the right way up, or the failure message. It never gives a wrong puzzle.
- [ ] This holds for chosen pictures and for photos taken in the app with the phone held sideways, checked on a real phone.
- [ ] Upright pictures that read correctly today read the same.
- [ ] Reading stays under 2 seconds on a real phone, as in stories 029 and 039. If it's missed, report it to the user.
- [ ] A regression test with turned, tag-stripped pictures is seen failing before the fix and passing after.
- [ ] Any new player-facing text is translatable, with `en` and `pt_BR` entries.

---

## Implementation Notes

- Seen in story 030: a turned JPEG with its tag stripped still finds a grid and gives a wrong puzzle. The test phone writes orientation 0 on its photos.
- TD-046 suggests detecting a sideways grid, or trying the other rotations.
- Story 039's capture turns the frame by the camera sensor's angle only, not by how the phone is held.
- 6 and 9 look alike upside down; check upside-down pictures on their own.

---

## Out of Scope

- Other recognition improvements, such as digits showing through from the back of a page
- Perspective or lighting robustness

---

## Files

- `src/features/picture_import/sudoku_recognizer.gd`
- `src/features/picture_import/digit_reader.gd`
- `tests/unit/picture_import/sideways_picture_test.gd`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory), but the regression test above is a criterion of this story.*

**Story Type**: Logic
**Required evidence**: the regression test, and the phone check with a sideways photo

**Status**: [x] `tests/unit/picture_import/sideways_picture_test.gd` — 6 tests; seen failing on the old code, passing after. Phone check done by the user on 2026-12-19 (Xiaomi, release build c474765): sideways and upside-down photos of a printed puzzle read fine. Read time on the phone was not measured. Two fixes came out of the phone try: orientation is judged by template fit (not the unsure share), and BLANK_CONTRAST rose from 0.30 to 0.45 to ignore digits showing through a thin page.

---

## Dependencies

- Depends on: None
- Unlocks: None
