# Story 041: Lessons show why the technique works

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-29

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 4` (lesson flow: explain on a hand-built board, highlight the pattern, then a guided step)

Playtest feedback (user, 2026-11-27): in the Simple Chains lesson it is not
visible why the highlighted 1s form a chain, since there are other 1s in row 6
and column 2. The lesson's logic is correct; the screen does not show it:

- The text says the chain alternates two colors, but all four cells look the same.
- Nothing shows the links: column 9, the bottom-right box and row 9 each have only two places for 1.
- The cell to answer is described only in words.

The 10 lessons' logic is already checked by
`tests/integration/lesson/lesson_data_test.gd`. No test checks that a lesson
teaches it, so all 10 are reviewed here.

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] Before any lesson data or code changes, the user is shown a review of all 10 lessons: for each, what a new player cannot see, the proposed new English text, and what will be highlighted. The user approves it, with any changes, and the approved version is recorded.
- [ ] Every pattern caption names the unit or units that make the pattern (which row, column or box) and says what is true of the digit there.
- [ ] A lesson can show the pattern in more than one step, each with its own text and highlights. How many steps a lesson has is set in its data file.
- [ ] A lesson can show two groups of pattern cells that look different from each other, and can highlight a whole row, column or box.
- [ ] The two groups differ by more than color (a mark, letter or border), so they can be told apart without color vision.
- [ ] Simple Chains shows each link with its unit, then the two alternating groups, then why the answer cell sees both.
- [ ] XY-Wing shows the pivot differently from the two wings. X-Wing and Swordfish show the lines the pattern lives in and the lines the digit is erased from.
- [ ] Every step's claim is true on that lesson's board. Tests check each highlighted unit against the claim made for it (for example, a link's unit has exactly two places for the digit).
- [ ] The guided step still accepts the same answer, and the existing lesson data tests pass.
- [ ] All changed or new player-facing text is translatable, with `en` and `pt_BR` entries. The user reviews the `pt_BR` text.
- [ ] Text and highlights are readable and not clipped at the phone size, in both languages.

---

## Implementation Notes

- Lesson data is `src/data/lessons/<technique>.json`; the screen is
  `src/ui/lesson/lesson_screen.gd`. Today it has one pattern step
  (`pattern`, `pattern_caption`) drawn with `BoardView.highlight_cells` and
  `highlight_candidates`.
- Prefer extending the data format over per-technique code.
- Captions name rows and columns in words ("the ninth column"). On screen the
  board has no numbering, so highlighting the unit is what makes the words
  followable.
- Keep each text short: casual players, 5-minute sittings. More steps are better
  than longer text.
- A lesson board may be replaced if no wording can make it clear. Ask the user
  first.

---

## Out of Scope

- The drills (story 040), including Simple Chains asking for the whole chain and the faint selection tint
- Solver explanations
- New techniques, or changes to how the detector finds them
- Numbered rows and columns on the board

---

## Files

src/data/lessons/hidden_pair.json
src/data/lessons/hidden_single.json
src/data/lessons/naked_pair.json
src/data/lessons/naked_single.json
src/data/lessons/naked_triple.json
src/data/lessons/pointing_pair.json
src/data/lessons/simple_chains.json
src/data/lessons/swordfish.json
src/data/lessons/x_wing.json
src/data/lessons/xy_wing.json
src/data/palette_light.tres
src/translations/en.pot
src/translations/pt_BR.po
src/ui/board/board_view.gd
src/ui/board/cell_view.gd
src/ui/lesson/lesson_screen.gd
src/ui/ui_palette.gd
tests/integration/lesson/lesson_data_test.gd
tests/unit/localization/translation_coverage_test.gd
tests/unit/ui/palette_contrast_test.gd
tests/integration/lesson/lesson_screen_test.gd

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory). The look is not.*

**Story Type**: UI
**Required evidence**: retained screenshots in `production/qa/evidence/story-041-lesson-explanations-review/` of every pattern step of all 10 lessons in `en` and `pt_BR`, and the approved review

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-042-shared-palette-blue-white.md` (new highlight colors come from the shared palette)
- Unlocks: `production/epics/sudoku-apprentice/story-043-tab-bar-and-lesson-path.md`

---

## Completion Notes
**Completed**: 2026-11-29
**Criteria**: 11/11 passing (none deferred)
**Deviations**: Advisory: the lesson board takes no digits during explain cards and steps (not in the approved review); the new mark colors had no art-direction review; `prototypes/lesson-capture/` uses the old lesson format and `gen_lessons.gd` would overwrite the new data; existing pt_BR wording differs between the title "Único Óbvio" and "Únicos nus" in explain card 2. Out of scope: `src/app/app_root.tscn` carries the testing flag `unlock_all_for_testing = true` (kept out of commits).
**Test Evidence**: `production/qa/evidence/story-041-lesson-explanations-review/`; `tests/integration/lesson/lesson_data_test.gd`, `tests/integration/lesson/lesson_screen_test.gd`
**Run result**: OBSERVED — step-by-step lessons in en and pt_BR, `production/qa/evidence/story-041-lesson-explanations-review/`
**Reviewed by**: self, no independent review
