# `SolverSession.show_rest()` timing (story 031, TD-036)

**Date**: 2026-11-06
**Phone**: Xiaomi 15T Pro (adb model 2506BPN68G, Android 16)
**Build**: temporary arm64 debug build that ran the timing at app start and printed to the log. The temporary edit to `src/app/app_root.gd` was removed afterwards.
**What is timed**: `session.show_rest()`, which the "Show the rest" button calls, with a new session per sample. Drawing the screen afterwards is not included.

| Puzzle | Steps kept | Cells filled by trial | Desktop (ms) | Phone (ms) |
|---|---:|---:|---:|---:|
| AI Escargot | 1 | 57 | 28 | 34-35 |
| Inkala 2012 | 0 | 60 | 142-145 | 174-175 |
| Easter Monster | 0 | 60 | 74 | 91 |
| Second stuck puzzle (story 031) | 20 | 56 | 115-116 | 228-229 |

Phone: three launches of the app, five samples each. Desktop: one run of five samples.

**Worst case on the phone: 229 ms**, once, when the button is pressed.

Inkala 2012 and Easter Monster were typed from memory, and their source was not checked. Both ran as stuck with zero kept steps, as the story says those puzzles do. This table covers four puzzles, on one phone, so a harder puzzle or a slower phone would take longer.

Nobody has pressed the button on the phone with these puzzles, so the number has not been judged by eye.

**Decision, user, 2026-11-06:** no speed-up. 229 ms is not counted as a visible stall, and TD-036 is closed.

## Screen check

`solver-step-3-explanation.png`, `solver-stuck-at-end.png` and `solver-after-show-rest.png` show the real solver screen on desktop, using the second stuck puzzle, after the `SolverSession` change. A script drove the screen's own methods: 56 steps were added and the board ended solved.
