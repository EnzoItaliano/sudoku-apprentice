# Story 009: Path touch handling and polish

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 6 (follow-up to story 006: TD-007, TD-008, TD-009 in docs/tech-debt-register.md)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the story 006 review findings (touch scrolling, flow robustness and polish):*

- [ ] A drag that starts on a technique node and scrolls the list does not open that technique and does not show the locked message; a short tap still does both (checked with synthetic press-drag-release and press-release events).
- [ ] If a lesson or practice fails to start (for example, a missing data file), the flow screen closes and the path shows a short message instead of an empty screen with only Back.
- [ ] A second `lesson_completed` or `practice_completed` in the same frame cannot create a second practice screen or mark progress twice.
- [ ] Replacing the progress object through `setup()` after the screen is ready disconnects the old object, and Back works even if the technique list failed to load.
- [ ] The title height and header gap are documented exports (no hardcoded 64 or 14); the zigzag setting either shifts alternate nodes sideways or is removed (the choice is recorded in the Completion Notes); the dead space between the title and the first node is reduced.
- [ ] Unlock behaviour is unchanged: `prototypes/path-capture/verify_progress.gd` still passes all its checks, and a fresh start shows only the first technique available.
- [ ] Retained screenshots show the polished path and the failed-start message.

---

## Implementation Notes

- Scroll-versus-tap behaviour is from the reviewer's memory of Godot, so verify it with synthetic events (and, if possible, a real touch device) rather than trusting the setting alone.
- Keep the Back header and the testing option (`--unlock-all`) working.

---

## Out of Scope

- XP and streak display (story 010)
- Keyboard focus (story 011)

---

## Files

- `src/ui/path/skill_path_screen.gd`
- `prototypes/path-capture/verify_touch.gd` (new, throwaway)
- `prototypes/path-capture/verify_fail.gd` (new, throwaway)
- `prototypes/path-capture/capture.gd` (new `failed` state)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory, never "must exist and pass"), but a UI story's retained screenshot is not.*

**Story Type**: UI
**Required evidence**: retained screenshots in `production/qa/evidence/story-009-path-touch-and-polish/` of the polished path and of the failed-start message

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-006-skill-path-and-unlocks.md`
- Unlocks: `production/epics/sudoku-apprentice/story-010-show-xp-and-streak.md`, `production/epics/sudoku-apprentice/story-011-keyboard-control.md`

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 7/7 passing (AC-1, AC-3 and AC-4 confirmed by the user, not observed on screen)
**Deviations**: Zigzag setting kept and now shifts alternate nodes sideways (not removed). Advisory: drag-scroll checked only under desktop touch emulation, not a real device; a desktop mouse drag from a node also scrolls the list under touch emulation; path-capture README does not mention the new scripts. Out of scope: prototypes/path-capture/verify_touch.gd, verify_fail.gd and capture.gd changed.
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-009-path-touch-and-polish/`
**Reviewed by**: self, no independent review
