# Story 028: Picture import — prototype and go/no-go

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-06

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 11 (picture input "if feasible offline"; this story decides whether it is)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal). Godot has no built-in digit recognition; everything below is written in GDScript with the `Image` class.

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] A throwaway prototype in `prototypes/picture-import/` has a README with the `PROTOTYPE - NOT FOR PRODUCTION` header, the hypothesis, how to run it, its status and its findings.
- [ ] A sample set exists in `prototypes/picture-import/samples/` with the correct 81-character answer for each picture: at least 10 pictures, a mix of clean screenshots (some generated from the app's own board) and real photos supplied by the user, including a few slightly rotated or unevenly lit.
- [ ] The prototype reads an image file, finds the grid, splits it into 81 cells and recognizes the digits, fully offline: no network call and no cloud service.
- [ ] It outputs an 81-character puzzle string, and marks the cells it is unsure about.
- [ ] It reports, per picture and in total: cells read correctly, pictures read entirely correctly, and the time taken, on desktop and on the Android emulator.
- [ ] A decision is recorded in the README: PROCEED, PIVOT or KILL. Threshold for PROCEED, set by the user on 2026-11-06: at least 95% of cells correct on clean screenshots, at least 85% on straight photos, and at least 95% of printed digits read on both, with unsure cells marked.
- [ ] If PROCEED: a follow-up story is drafted for the real feature (image file picker and/or camera on Android and desktop, permissions, and sending the recognized puzzle to the solver screen for the player to correct). If PIVOT or KILL: the brief's item 11 is updated to say pictures are not supported.

---

## Implementation Notes

- Start with straight screenshots; photos with perspective need a corner-finding and warping step and are the main risk.
- Digit recognition options to compare: template matching against rendered digit images, or a small classifier written in GDScript; keep whichever is simpler and good enough.
- Run it through `/prototype` if you want the project's go/no-go workflow.

---

## Out of Scope

- Camera and gallery access, permissions, and the final UI: decided by the follow-up story
- The solver itself: stories 026 and 027

---

## Files

- `prototypes/picture-import/README.md`
- `prototypes/picture-import/recognizer.gd`
- `prototypes/picture-import/benchmark.gd`, `prototypes/picture-import/benchmark.tscn`
- `prototypes/picture-import/gen_samples.gd`, `prototypes/picture-import/gen_samples.tscn`
- `prototypes/picture-import/train_classifier.gd`
- `prototypes/picture-import/android_bench.sh`
- `prototypes/picture-import/assets/` (glyphs, classifier weights)
- `prototypes/picture-import/samples/` (70 pictures, manifest, 8 real photos and their manifest in `photos/`, `rejects/`)
- `prototypes/picture-import/results/` (desktop, photo and emulator reports)
- `production/epics/sudoku-apprentice/story-029-picture-import-feature.md` (follow-up story, drafted)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory).*

**Story Type**: Integration
**Required evidence**: the prototype README with the measured results and the recorded decision

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-06
**Criteria**: 7/7 passing (none deferred)
**Deviations**: Advisory: the PROCEED threshold line was edited to record the user's stricter bar (approved by the user).
**Test Evidence**: waived at qa.level minimal; the prototype README and `results/` carry the measured results and decision
**Reviewed by**: self, no independent review
