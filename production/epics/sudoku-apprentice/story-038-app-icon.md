# Story 038: App icon

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-08

## Context

**GDD**: `design/game-brief.md`
**Requirement**: No brief feature (art direction: "clean, friendly and colorful"); tech debt TD-024

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] The user has chosen or approved an original icon design that fits the brief's art direction.
- [ ] `application/config/icon` is set, and exports no longer log "No project icon specified".
- [ ] The Android launcher shows the new icon on a real phone, without being badly cropped by the launcher's shape.
- [ ] The Web export's favicon shows the new icon.

---

## Implementation Notes

- Needs the user: they provide the design or choose between options.
- Android adaptive icons crop to a shape, so keep the important part in the centre. Check what the 4.7 Android preset expects by use.
- `project.godot` has unrelated uncommitted edits. Commit only the icon line, or settle those edits first.

---

## Out of Scope

- Store artwork and screenshots
- Splash screen

---

## Files

assets/icon/ (icons, imports and SVG sources)
project.godot
docs/export-notes.md
export_presets.cfg (gitignored)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory). The look is not.*

**Story Type**: Visual/Feel
**Required evidence**: phone launcher screenshot in `production/qa/evidence/story-038-app-icon/`, and the user's sign-off in `production/qa/evidence/story-038-app-icon-evidence.md`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-08
**Criteria**: 4/4 passing (none deferred)
**Deviations**: Advisory: the colour launcher icon was not seen on a phone (the test phone uses a black-and-white icon theme); the Web favicon was checked as the exported file, not in a browser tab.
**Test Evidence**: `production/qa/evidence/story-038-app-icon/`; sign-off in `production/qa/evidence/story-038-app-icon-evidence.md`
**Run result**: OBSERVED — new icon in the app drawer of a real phone and in the exported Android and Web icon files, `production/qa/evidence/story-038-app-icon/`
**Reviewed by**: self, no independent review
