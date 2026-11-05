# Story 015: Gamepad support

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Brief MVP feature 1 (follow-up to story 011: TD-010 in docs/tech-debt-register.md)`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal). Check `docs/engine-reference/godot/` for input and focus API changes before writing code.

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] With a gamepad, the D-pad / left stick moves focus on the path screen, lesson screen and practice screen (board cells, digit pad, buttons).
- [ ] The accept button activates the focused control (open a technique, place a digit, press Finish/Hint); the back button returns to the path screen or the previous step.
- [ ] Focus is always visible (reuses the focus styles from story 011) and never lands on a disabled control.
- [ ] No input action is hardcoded to a device; gamepad bindings are defined as InputMap actions alongside the keyboard ones.
- [ ] A full lesson and a practice puzzle can be played with a gamepad only, tried with a real controller or a simulated one; what was actually tried is stated in the Completion Notes.
- [ ] Retained screenshots of each screen with gamepad focus visible.
- [ ] TD-010 is marked Resolved in `docs/tech-debt-register.md` (or its remaining part is stated).

---

## Implementation Notes

- Build on the keyboard focus work in story 011; Godot's `ui_accept`, `ui_cancel` and directional `ui_*` actions already map to gamepad buttons.
- Do not claim controller behaviour that was not tried.

---

## Out of Scope

- Button remapping UI, rumble, on-screen button prompts

---

## Files

- `project.godot` — joypad events on the board and back actions, new board_place / board_digit_prev / board_digit_next actions, ui_accept re-listed with the A button
- `src/ui/board/board_view.gd` — gamepad input, chosen-digit ring on the pad
- `tests/integration/board/board_gamepad_test.gd` — 6 test functions (new, simulated joypad events)
- `prototypes/gamepad-capture/` — throwaway harness and README (new)
- `production/qa/evidence/story-015-gamepad-support/` — 6 screenshots and stamp

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory), but a UI story's retained screenshot is not.*

**Story Type**: UI
**Required evidence**: retained screenshot of each screen touched in `production/qa/evidence/story-015-gamepad-support/`

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-011-keyboard-control.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 7/7 passing (TD-010 stays Open for the real-controller part)
**Gamepad layout (first guess)**: D-pad / left stick move the cell; LB/RB choose the digit; X places it; Y toggles Pencil; Select clears; A presses the focused button; B goes back.
**Found on the way**: `ui_accept` had no joypad binding in this project, so A did nothing until it was re-listed in `project.godot` (Enter, Keypad Enter, Space kept).
**Deviations**: Advisory: only tried with simulated joypad events, never a real controller (recorded in TD-010). Out of scope: the path, lesson and practice screens needed no change.
**Test Evidence**: screenshots in `production/qa/evidence/story-015-gamepad-support/`; `tests/integration/board/board_gamepad_test.gd` (6 tests, full suite 228/228 passing); `verify_keyboard.gd` FAILS: 0
**Reviewed by**: self, no independent review
