# Story 011: Keyboard control on desktop

> **Epic**: sudoku-apprentice
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-05

## Context

**GDD**: `design/game-brief.md`
**Requirement**: `Follow-up requested by the user: keyboard control for the computer version (extends Brief MVP features 1, 4, 5 and 6). Gamepad stays tech debt TD-010.`

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH (per `docs/engine-reference/godot/VERSION.md`)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal). Godot 4.6 split mouse/touch focus from keyboard/gamepad focus: check `docs/engine-reference/godot/` before using focus APIs.

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*The app is touch-first; this story makes the desktop version fully playable with a keyboard:*

- [ ] Path screen: Up/Down arrows (and Tab / Shift+Tab) move a visible keyboard focus between technique nodes; Enter or Space opens the focused available technique; on a locked node it shows the locked message.
- [ ] Lesson and practice screens: Enter or Space presses the focused primary button (Next, Finish, Hint, Next puzzle); Esc triggers Back.
- [ ] Board: arrow keys move the selected cell; keys 1 to 9 place the digit (or toggle a note when Pencil is on); Backspace or Delete clears the player's entry; one key (P) toggles Pencil mode.
- [ ] Keyboard focus is always visible (a clear focus style on buttons and on the selected cell), and the mouse/keyboard focus split of Godot 4.6 does not hide it.
- [ ] Key bindings are input-map actions defined in `project.godot` (no hardcoded key codes in scripts) so they can be rebound later.
- [ ] Mouse and touch behaviour is unchanged: the same signals are emitted and the existing verification scripts (`verify_progress.gd`, `verify_save.gd`, `verify_lessons.gd`, `verify_practice.gd`) still pass.
- [ ] In a lesson, the guided move can be completed with the keyboard only: a placement lesson (Naked Single) and an elimination lesson (Naked Pair).
- [ ] In practice, a puzzle can be solved with the keyboard only.
- [ ] Retained screenshots show the visible keyboard focus on the path and on the board.

---

## Implementation Notes

- Replace `FOCUS_NONE` on buttons and the board where keyboard focus is needed; give focus a visible style (the current styles deliberately have no focus look).
- Digit keys should reuse `BoardView.enter_digit` so placement, notes and signals stay identical to the pad.
- After a lesson/practice swap, move focus to a sensible control (the primary button) so keys keep working.

---

## Out of Scope

- Gamepad support and button rebinding UI (TD-010 keeps gamepad)
- Scalable text and colorblind modes

---

## Files

- `project.godot` (input map actions only)
- `src/ui/board/board_view.gd`
- `src/ui/board/cell_view.gd`
- `src/ui/lesson/lesson_screen.gd`
- `src/ui/lesson/lesson_screen.tscn`
- `src/ui/practice/practice_screen.gd`
- `src/ui/practice/practice_screen.tscn`
- `src/ui/path/skill_path_screen.gd`
- `src/ui/path/skill_path_screen.tscn`
- `prototypes/keyboard-capture/verify_keyboard.gd` (new, throwaway)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

*Governed by `qa.level`: at `qa.level: minimal` tests are **waived** (advisory, never "must exist and pass"), but a UI story's retained screenshot is not.*

**Story Type**: UI
**Required evidence**: retained screenshots in `production/qa/evidence/story-011-keyboard-control/` of the visible keyboard focus on the path and on the board

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sudoku-apprentice/story-008-practice-fixes.md`, `production/epics/sudoku-apprentice/story-009-path-touch-and-polish.md`, `production/epics/sudoku-apprentice/story-010-show-xp-and-streak.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-11-05
**Criteria**: 9/9 passing
**Deviations**: Advisory: disabled Finish button shows a focus ring; screenshots are wide-window, not 540x960; only synthetic key events tried, no physical keyboard; Esc handled on the path screen; first arrow press selects cell 0. Out of scope: `prototypes/keyboard-capture/verify_keyboard.gd`.
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-011-keyboard-control/`
**Reviewed by**: self, no independent review
