# Story 037: pt_BR review and template refresh

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Config/Data
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-07

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 8`; tech debt TD-029, TD-032, TD-033, TD-044

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] `src/translations/en.pot` holds every player-facing string in the code, including the daily-challenge strings (TD-032).
- [ ] The user has reviewed the pack strings, and the locked wording is consistent: "Bloqueada" and "Bloqueado" are settled, as is "Avançado" for "Expert" (TD-029).
- [ ] The user has reviewed the solver explanation wording: the 11 templates, the "L3C5" cell names and the "Em %s" / "de %s" phrasing (TD-033).
- [ ] The user has reviewed the 20 picture-import strings, including the clear-digit hint (TD-044).
- [ ] Every string changed still fits its screen in `pt_BR`.

---

## Implementation Notes

- Needs the user: they decide the wording. Show each draft string with its English source, and write nothing until they've chosen.
- TD-033 asks for a native speaker's review. Claude's suggestions don't count as that review.
- Check for TD-032's missing strings first, since other stories may have added some. Stories 032 and 033 may also add new strings, so running this after them saves repeating it.

---

## Out of Scope

- Languages other than English and Brazilian Portuguese
- Any change to the English text, unless the user asks

---

## Wording Approval (2026-12-07)

Reviewed by the user, a native Brazilian Portuguese speaker (their own statement).

- Packs: "Avançado" for "Expert" kept. The shared locked message is now `Conclua "%s" primeiro.`;
  pack rows keep "Bloqueado" and the lesson path keeps "Bloqueada".
- Solver: the 11 templates and the "L3C5" cell names approved, with two rewordings (hidden pair,
  XY-Wing). Units now read "na linha 3" / "do bloco 2" instead of "Em linha 3" / "de bloco 2".
- Picture import: approved as listed, including the clear-digit hint.

---

## Files

src/features/solver/step_explainer.gd
src/translations/en.pot
src/translations/pt_BR.po
tests/unit/localization/translation_coverage_test.gd
tests/unit/solver/solver_engine_test.gd

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Config/Data
**Required evidence**: none required at `qa.level: minimal`; the user's approval of the wording is noted in the story

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-07
**Criteria**: 5/5 passing (none deferred)
**Deviations**: Advisory: long solver explanations need scrolling inside their box (predates this story); the unit fix changed `step_explainer.gd` in a translation-only story, with no specialist check.
**Test Evidence**: `production/qa/evidence/story-037-ptbr-review-and-template-refresh/`; the user's wording approval above
**Run result**: OBSERVED — pt_BR locked messages and the longest solver explanation of each technique, `production/qa/evidence/story-037-ptbr-review-and-template-refresh/`
**Reviewed by**: self, no independent review
