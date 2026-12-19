# Story 049: Explain the drill when hearts run out

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic + UI
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-19

## Context

**GDD**: `design/game-brief.md`
**Requirement**: user request 2026-12-19: after failing the drill an explanation should appear. Decisions: when hearts run out; all drills (lessons and daily); written answer plus the pattern marked on the board.

**ADR Governing Implementation**: N/A (minimal — no ADRs)

## Acceptance Criteria

- [x] At zero hearts the drill screen shows the drill that was failed, not the restarted one, with the pattern cells highlighted and the candidates to remove marked.
- [x] A written answer is shown, built by the solver's `StepExplainer` (cells, units, digits), in `en` and `pt_BR`.
- [x] Which instance is explained: the confirmed pattern when the player got that far, else the instance sharing most cells with the selection.
- [x] The board is locked and Hint is off while the answer is shown; "Try again" restarts the session from drill 1 with full hearts.
- [x] Every real drill (lesson and daily) can be explained; a test sweeps them all.
- [x] A single wrong tap keeps today's short message.

## Out of Scope

- Explaining each wrong move; an explain button.

## Files

- `src/features/practice/drill_session.gd` — `failure`
- `src/ui/practice/drill_screen.gd` — `_show_failure`
- `src/translations/en.pot`, `pt_BR.po`
- `tests/integration/practice/drill_failure_test.gd` — 7 tests

## Test Evidence

`production/qa/evidence/story-049-drill-failure-explained/`. Real-phone check not done yet.
