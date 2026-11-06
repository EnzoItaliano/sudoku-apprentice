# Story 038: App icon

> **Epic**: sudoku-apprentice
> **Status**: Ready
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-06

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

- `assets/` (new: icon files)
- `project.godot`
- `export_presets.cfg` (gitignored)
- `production/qa/evidence/story-038-app-icon/`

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
