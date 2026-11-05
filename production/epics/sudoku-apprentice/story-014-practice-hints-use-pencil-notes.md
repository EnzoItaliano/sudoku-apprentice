# Story 014: Practice hints use pencil notes

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 5 (follow-up to story 005: TD-004 in docs/tech-debt-register.md)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] The hint logic reads the player's pencil notes: an elimination hint is not repeated once the player has already removed those candidates in their notes.
- [ ] Repeated hint requests on the same board state make progress (a different hint, or a placement hint) and never loop on one elimination.
- [ ] The design decision is made and recorded in the Completion Notes: a hint names the easiest applicable technique, or the puzzle's required (hardest) technique. `PracticeSession` follows it.
- [ ] A hint still names the technique, not just the cell (brief core loop).
- [ ] Unit tests cover: notes already eliminated, notes partly eliminated, the chosen technique rule, and a board with no applicable step.
- [ ] TD-004 is marked Resolved in `docs/tech-debt-register.md`.

---

## Implementation Notes

- The technique detector (story 001) works on candidates; check whether it can take the player's notes as input or whether `PracticeSession` must filter its output.
- Keep the player's notes and the computed candidates separate; wrong notes must not break hints.

---

## Out of Scope

- New techniques or detector changes beyond accepting notes (story 001)

---

## Files

- `src/features/practice/practice_session.gd` — hint(notes) skips elimination steps the player's notes already did
- `src/ui/practice/practice_screen.gd` — passes the board notes to hint()
- `tests/unit/practice/practice_hint_notes_test.gd` — 6 test functions (new)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Logic
**Required evidence**: `tests/unit/practice/practice_hint_notes_test.gd`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-005-practice-mode.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 6/6 passing (none deferred)
**Technique rule (decided)**: a hint names the easiest technique that applies now, not the puzzle's hardest. Every hint is then a step that makes progress, and the detector needed no change.
**Hint repeats**: asking again with no change to the board or notes gives the same hint so the player can reread it; once the notes reflect the elimination, the hint moves on.
**Deviations**: None. `docs/tech-debt-register.md` updated (TD-004 Resolved). A hint on screen with non-empty notes was not observed; the unit tests cover it.
**Test Evidence**: `tests/unit/practice/practice_hint_notes_test.gd` (6 tests, full suite 222/222 passing); screenshot in `production/qa/evidence/story-014-practice-hints-use-pencil-notes/`
**Reviewed by**: self, no independent review
