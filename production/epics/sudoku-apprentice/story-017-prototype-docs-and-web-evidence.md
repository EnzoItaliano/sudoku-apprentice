# Story 017: Prototype docs and web evidence

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Config/Data
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 7 (documentation follow-up to stories 005 and 012: TD-006, TD-019 in docs/tech-debt-register.md)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] Every prototype folder that remains (`board-capture`, `lesson-capture`, `practice-capture`, `keyboard-capture`, and others found) has a README with the "PROTOTYPE - NOT FOR PRODUCTION" header; `practice-capture`'s README gains the header. (Prototype folders removed by story 016 need none.)
- [ ] The Callable / `@export_file` / `@export_dir` uses that the pinned engine docs do not cover are listed in the prototype READMEs or checked against the 4.7 docs, with the result noted.
- [ ] A web export is run and retained screenshots are saved in `production/qa/evidence/story-012-export-and-save-hardening/` (path screen, after a lesson, after a reload showing kept progress).
- [ ] Private-browsing behaviour of the web build is tried and recorded, or the note says it was not tried and why.
- [ ] The "Verification results" section of `docs/export-notes.md` is filled with what was actually seen.
- [ ] TD-006 and TD-019 are marked Resolved in `docs/tech-debt-register.md`.

---

## Implementation Notes

- The web screenshots need a browser run by the user; do not write results that were not observed.
- Check with story 016 first so READMEs are not written for prototypes about to be deleted.

---

## Out of Scope

- Android verification: story 018

---

## Files

- `prototypes/board-capture/README.md`, `prototypes/lesson-capture/README.md` — new, with the PROTOTYPE header
- `prototypes/path-capture/README.md`, `prototypes/practice-capture/README.md`, `prototypes/progress-save/README.md`, `prototypes/gamepad-capture/README.md` — header added or README completed; engine-doc check noted
- `docs/export-notes.md` — "Verification results" filled with what was observed (Firefox only)
- `docs/tech-debt-register.md` — TD-006 and TD-019 Resolved; TD-016 text updated
- `production/qa/evidence/story-017-prototype-docs-and-web-evidence/` — 15 screenshots and stamp

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Config/Data
**Required evidence**: retained web screenshots and the filled `docs/export-notes.md` section

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-012-export-and-save-hardening.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 6/6 passing (the engine-doc check is "by use" only; the day number was observed indirectly)
**Web results**: Firefox 159 on Linux (UTC) only, driven by a script. The build starts on the path screen with all ten techniques; a keyboard lesson gives XP 10 / Streak 1; progress survives a reload and a browser restart; in a private session it survives a reload and is dropped after the browser restarts. A first "private" run was discarded because the `-private` flag was ignored in headless mode.
**Deviations**: Advisory: no smoke report (`production/qa/smoke-*.md`); Firefox only; the Web export process aborted at shutdown (exit 134) after packing, logged as TD-023. Out of scope but intended: TD-016's register text updated.
**Test Evidence**: 15 screenshots and a stamp in `production/qa/evidence/story-017-prototype-docs-and-web-evidence/`; results in `docs/export-notes.md`
**Reviewed by**: self, no independent review
