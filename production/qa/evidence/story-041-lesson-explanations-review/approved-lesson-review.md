# Story 041, stage 1: review of the 10 lessons

Status: **approved by the user on 2026-11-29**, as written, with the decisions below.

## Overview

| # | Lesson | Main thing a new player cannot see | Steps now -> proposed | Other text changes |
|---|--------|------------------------------------|:---:|--------------------|
| 1 | Naked Single | Which digits the row and column rule out | 1 -> 4 | none |
| 2 | Hidden Single | Why the other cells of the row refuse the 7 | 1 -> 4 | none |
| 3 | Naked Pair | Which box, and why 3 and 8 are "used up" | 1 -> 4 | `wrong_generic`, `wrong_cell` |
| 4 | Hidden Pair | That 3 and 5 appear nowhere else in the column | 1 -> 4 | none |
| 5 | Pointing Pair | The box, then the column it points along | 1 -> 3 | `prompt` |
| 6 | Naked Triple | Which row; why notes look incomplete | 1 -> 5 | none |
| 7 | X-Wing | The two columns, the two ways, the erase rows | 1 -> 5 | `prompt` |
| 8 | XY-Wing | Pivot and wings look identical | 1 -> 6 | none |
| 9 | Swordfish | The three rows, the three columns, the two ways | 1 -> 7 | `prompt`, `success` |
| 10 | Simple Chains | The links, the two groups, why the answer sees both | 1 -> 7 | explain card 2 |

All guided answers are **unchanged**. All boards can be made clear; **no board needs replacing**.

## How the highlights read (proposed once, for all lessons)

| Mark | Look | Meaning |
|------|------|---------|
| **A cell** | Today's highlight fill, **solid** thick border | Main pattern cells |
| **B cell** | Second fill, **dashed** thick border | The other group (wing, blocker, other chain color) |
| **X cell** | No fill, **double** border, letter X | Cell outside the pattern being examined (Simple Chains only) |
| **Letter** | Small letter in a note slot the cell does not use | Shown only where a caption refers to it: A/B, P/W, X |
| **Frame** | Solid outline and light tint around a whole row, column or box | The unit that makes the pattern |
| **Dashed frame** | Dashed outline, no tint | A line you look along: where notes get erased, or what a cell can see |
| **Pill** | Today's filled candidate pill | The note the caption is about |

- Groups differ by border style (and letter), so they do not depend on color.
- Letters are translatable (pivot/wing initials differ in pt_BR).
- Unless a lesson says otherwise, **during your turn** the board keeps the last step's highlights.
- Exact colors and line weights are not decided here (shared palette; art direction to confirm).

Reading this file: R3C5 means third row, fifth column (counted from the top and from the left). Captions never use this notation.

## How claims were checked

Python scripts next to this file (`lib.py`, `dump.py`, `an.py`, `an2.py`, `claims.py`) load each lesson JSON, use the lesson's own `candidates` when present and otherwise the basic notes computed from `board` (same rule as `BoardState.from_string`), and solve the board.

- `claims.py`: 49 assertions behind the steps below, **49 pass, 0 fail**. The two-arrangement claims (X-Wing, Swordfish) and "only cell that sees both" (XY-Wing, Simple Chains) were enumerated in `an2.py`.
- Each board has exactly one solution (with basic notes), and each answer agrees with it.
- The game was not launched, and the project tests were not run (nothing changed).

## Problems in the current texts and screen

| Where | Problem | Proposed fix |
|-------|---------|--------------|
| All explain cards | They talk about pencil marks, but the screen shows **no notes** until the pattern step (`show_candidates_from` runs only there) | Show notes during the explain cards too (open question 2) |
| Naked Pair `wrong_generic` | Unclear: "the cell in the top-left box that still has an 8 noted". **Three** cells there have an 8 (the pair and the answer) | New text below |
| Naked Pair `wrong_cell` | Simplified: "The pair only affects the other cells of the top-left box". The pair also shares the second row (which has nothing to erase) | New text below |
| Pointing Pair, X-Wing, Swordfish `prompt` | Reads as false on screen: "No other cell ... can hold a 3/7", while one such cell still shows that note | New prompts below |
| Swordfish `success` | Unclear: the first column's 7 comes from "the second, fifth or ninth row", but the second row's first cell already holds a 1 | New text below |
| Hidden Single caption | "the 7 marked in red" relies on color | Removed by the new steps |
| Simple Chains caption | True, but names no unit; the cells look alike | New steps below |
| Simple Chains explain card 2 | Speaks of "colors"; groups become letters | New text below |
| Naked Triple, X-Wing, Swordfish boards | Notes are already trimmed (15, 5 and 11 cells have fewer notes than row/column/box alone would give); nothing says so | One intro step in Naked Triple (open question 3) |

Every other current factual claim checked out on its board.

---

## 1. Naked Single

**Cannot see:** the caption says the row, column and box "together contain every digit except 5", but nothing shows which digit comes from where. The only visible clue is the red 5.

| Step | New text | Highlight |
|:--:|----------|-----------|
| 1 | Look at this cell in the bottom row, second from the left. Which digits can it still hold? | A: R9C2 |
| 2 | The bottom row already has 1, 3, 4, 6, 7, 8 and 9. Here, only 2 or 5 are left. | Frame: row 9. A: R9C2 |
| 3 | The second column already has a 2, near the top. So 2 is out. | Frame: column 2. A: R9C2. B: R2C2 (the 2) |
| 4 | The bottom-left box adds nothing new. Only 5 is left: it is the one pencil mark, so it goes here. | Frame: box 7. A: R9C2. Pill: 5 in R9C2 |

- **During your turn:** A: R9C2 and the pill (as today). No frame.
- **Unchanged:** explain, `prompt`, `success`, all `wrong_*`.
- **Answer unchanged:** place 5 in R9C2.
- **Checked:** row 9 holds exactly {1,3,4,6,7,8,9}; R2C2 = 2; box 7 holds {3,7,8}, all already counted; R9C2 is the only single-note cell on the board.

## 2. Hidden Single

**Cannot see:** two other cells in the row are empty; nothing shows why neither can take the 7. The caption just says to check.

| Step | New text | Highlight |
|:--:|----------|-----------|
| 1 | Look at this cell in the sixth row. It has two notes, 7 and 8. Which one goes here? | Frame: row 6. A: R6C6 |
| 2 | The sixth row has three empty cells. All three can hold an 8, so the 8 is not decided. | Frame: row 6. A: R6C6. Pills: 8 in R6C2, R6C3, R6C6 |
| 3 | The other two empty cells cannot hold a 7: this 7 is in the same box as both of them. | Frame: box 4. B: R5C2 (the 7). Pills: 8 in R6C2, R6C3 |
| 4 | So in the sixth row, only this cell can hold a 7. The 7 must go here. | Frame: row 6. A: R6C6. Pill: 7 in R6C6 |

- **During your turn:** A: R6C6 and the 7 pill (as today). No frame.
- **Unchanged:** explain, `prompt`, `success`, all `wrong_*`.
- **Answer unchanged:** place 7 in R6C6.
- **Checked:** empty in row 6: R6C2 (48), R6C3 (48), R6C6 (78); 7 has one place in row 6; R5C2 = 7 is in box 4 with R6C2 and R6C3.

## 3. Naked Pair

**Cannot see:** where the box is meant to be looked at, and why two cells with 3 and 8 stop other cells.

| Step | New text | Highlight |
|:--:|----------|-----------|
| 1 | In the top-left box, these two cells each have only two notes: 3 and 8. | Frame: box 1. A: R2C1, R2C2. Pills: 3, 8 |
| 2 | One must be the 3 and the other the 8. We do not know which yet. | same |
| 3 | They also share the second row, but it has no other empty cell. So look at the box. | Frame: row 2. A: same. Pills: 3, 8 |
| 4 | The top-left box gets its 3 and its 8 from this pair. No other cell in this box can be either. | Frame: box 1. A: same. Pills: 3, 8 |

- **During your turn:** step 4 highlights. R3C3 is not highlighted.
- **Changed `wrong_cell`:** "8 is the right note to erase, but not in that cell. Look in the top-left box, outside the pair. Try again."
- **Changed `wrong_generic`:** "Not quite. In the top-left box, outside the pair, find the cell with an 8 noted. Tap it, then tap 8."
- **Unchanged:** explain, `prompt`, `success`, `wrong_digit`.
- **Answer unchanged:** erase 8 from R3C3.
- **Checked:** R2C1 and R2C2 are both {3,8}; in box 1, 3 is only in the pair and 8 only in the pair and R3C3 (68); row 2's only empty cells are the pair.

## 4. Hidden Pair

**Cannot see:** that 3 and 5 are absent from every other cell of the column. The cells' extra notes hide the pair.

| Step | New text | Highlight |
|:--:|----------|-----------|
| 1 | Look at the second column. Only these two cells in it can hold a 3. | Frame: column 2. A: R3C2, R4C2. Pills: 3 |
| 2 | Now the 5. In the second column, only these same two cells can hold it. | Same frame and cells. Pills: 5 |
| 3 | The second column needs a 3 and a 5. These two cells must take them, one each. | Same. Pills: 3, 5 |
| 4 | That fills both cells. Any other note in them can be erased. | A: R3C2, R4C2. Pills: 3, 5 (no frame) |

- **During your turn:** step 4 highlights.
- **Unchanged:** explain, `prompt`, `success`, all `wrong_*`.
- **Answer unchanged:** erase 6 from R3C2.
- **Checked:** in column 2, 3 and 5 each have exactly the places R3C2 (356) and R4C2 (35).

## 5. Pointing Pair

**Cannot see:** which box, which column, and where the column continues outside the box.

| Step | New text | Highlight |
|:--:|----------|-----------|
| 1 | Look at the middle-left box. Only these two cells in it can hold a 3. | Frame: box 4. A: R4C3, R6C3. Pills: 3 |
| 2 | Both are in the third column. Wherever the box puts its 3, it lands in this column. | Frame: box 4. Dashed: column 3. A and pills: same |
| 3 | So the third column gets its 3 inside this box. No 3 can stay in the column outside it. | same as step 2 |

- **During your turn:** step 3 highlights. R1C3 is not highlighted.
- **Changed `prompt`:** "Pencil mode is on. The top cell of the third column still has a 3 noted. Tap that cell, then tap 3 to erase it."
- **Unchanged:** explain, `success`, all `wrong_*`.
- **Answer unchanged:** erase 3 from R1C3.
- **Checked:** box 4's places for 3: R4C3, R6C3. Column 3's places: R1C3 (36), R4C3, R6C3.

## 6. Naked Triple

**Cannot see:** that the three cells are tied by the **top row** (they sit in two different boxes), that "three digits in total" is the test, and why many cells show fewer notes than expected.

| Step | New text | Highlight |
|:--:|----------|-----------|
| 1 | Some notes on this board were already erased by earlier moves. Trust the notes you see. | none |
| 2 | In the top row, look at these three cells. Their notes are 3 7, 3 6 and 6 7. | Frame: row 1. A: R1C4, R1C8, R1C9 |
| 3 | Together they use only 3, 6 and 7. A cell does not need all three. | same. Pills: all six notes |
| 4 | Three cells, three digits: in the top row, these cells take the 3, the 6 and the 7. | same as step 3 |
| 5 | So no other cell in the top row can be a 3, a 6 or a 7. | same as step 3 |

- **During your turn:** step 5 highlights. R1C2 is not highlighted.
- **Unchanged:** explain, `prompt`, `success`, all `wrong_*`.
- **Answer unchanged:** erase 3 from R1C2.
- **Checked (lesson's own notes):** the cells are 37, 36, 67, union {3,6,7}; outside them, row 1 notes 3 only in R1C2 (13) and notes no 6 or 7. Without the earlier erasures R1C4 would also note a 6; the three cells would still use only 3, 6 and 7.

## 7. X-Wing

**Cannot see:** that the two **columns** are what matter, why the corners can only fall two ways, and that the **rows** are where erasing happens.

| Step | New text | Highlight |
|:--:|----------|-----------|
| 1 | Follow the 3. In the fifth column, only these two cells can hold it. | Frame: column 5. A: R2C5, R4C5. Pills: 3 |
| 2 | The ninth column is the same: its 3 fits only in the second or fourth row. | Frames: columns 5, 9. A: all four corners. Pills: 3 |
| 3 | These columns need a 3 each, in different rows. So both A cells are 3, or both B cells are. | Frames: columns 5, 9. A: R2C5, R4C9. B: R4C5, R2C9. Letters A/B. Pills: 3 |
| 4 | Either way, the second and fourth rows each get their 3 from one of these corners. | Dashed: rows 2, 4. Frames: columns 5, 9. A/B and pills: same |
| 5 | So no other cell in those two rows can be a 3. The fourth row has no other 3 noted. | same as step 4 |

- **During your turn:** step 5 highlights. R2C1 is not highlighted.
- **Changed `prompt`:** "Pencil mode is on. The far-left cell of the second row still has a 3 noted. Tap that cell, then tap 3 to erase it."
- **Unchanged:** explain, `success`, all `wrong_*`.
- **Answer unchanged:** erase 3 from R2C1.
- **Checked:** columns 5 and 9 each have 3 only in rows 2 and 4; exactly two arrangements exist (A and B); row 2 also has 3 in R2C1 only; row 4 has no other.

## 8. XY-Wing

**Cannot see:** which of the three identical highlights is the pivot, which unit connects each wing, both "if" cases, and what "sees both wings" means.

Letters here: **P** pivot (A style), **W** wings (B style).

| Step | New text | Highlight |
|:--:|----------|-----------|
| 1 | Start with the pivot, P, in the top-left corner. Its notes are 1 and 2. | P: R1C1. Pills: 1, 2 |
| 2 | One wing, W, shares the top-left box with the pivot. Its notes are 2 and 8. | Frame: box 1. P. W: R3C3. Pills: 2, 8 in R3C3 |
| 3 | The other wing shares the first column with the pivot. Its notes are 1 and 8. | Frame: column 1. P. W: R3C3, R5C1. Pills: 1, 8 in R5C1 |
| 4 | If the pivot is 1, the wing in the first column cannot be 1. So that wing is 8. | Frame: column 1. P, both W. Pills: 1 in R1C1, 8 in R5C1 |
| 5 | If the pivot is 2, the wing in the top-left box cannot be 2. So that wing is 8. | Frame: box 1. P, both W. Pills: 2 in R1C1, 8 in R3C3 |
| 6 | Either way, one wing is an 8. A cell that sees both wings can never be 8. | P, both W. Pills: 8 in R3C3, R5C1. No frame |

- **During your turn:** step 6 highlights. R5C3 is not highlighted; the player still finds it.
- **Unchanged:** explain, `prompt` (its "lower wing" is the first-column one, "upper wing" the box one), `success`, all `wrong_*`.
- **Answer unchanged:** erase 8 from R5C3.
- **Checked:** R1C1 = 12, R3C3 = 28 (box 1 with pivot), R5C1 = 18 (column 1 with pivot); R5C3 (78) is the only cell with an 8 that sees both wings (row 5 and column 3).

## 9. Swordfish

**Cannot see:** which three rows and three columns are meant (nine lines are hard to count with no numbering), that rows need only two of the three columns, and why the columns end up full.

| Step | New text | Highlight |
|:--:|----------|-----------|
| 1 | Follow the 7. In the second row, it fits only in the second and ninth columns. | Frame: row 2. A: R2C2, R2C9. Pills: 7 |
| 2 | In the fifth row, it fits only in the first and second columns. | Frame: row 5. A: R5C1, R5C2. Pills: 7 |
| 3 | In the ninth row, it fits only in the first and ninth columns. | Frame: row 9. A: R9C1, R9C9. Pills: 7 |
| 4 | Together, these three rows use only three columns: the first, second and ninth. | Frames: rows 2, 5, 9. Dashed: columns 1, 2, 9. A: all six. Pills: 7 |
| 5 | The rows need a 7 each, in different columns. Only two ways work: all A, or all B. | Frames: rows 2, 5, 9. A: R2C2, R5C1, R9C9. B: R2C9, R5C2, R9C1. Letters A/B. Pills: 7 |
| 6 | Either way, the first, second and ninth columns each get their 7 from these rows. | Frames: rows 2, 5, 9. Dashed: columns 1, 2, 9. A/B and pills: same |
| 7 | So no other cell in those three columns can be a 7. | same as step 6 |

- **During your turn:** step 7 highlights. R3C1 is not highlighted.
- **Changed `prompt`:** "Pencil mode is on. The first cell of the third row still has a 7 noted. Tap that cell, then tap 7 to erase it."
- **Changed `success`:** "Brilliant! The first column's 7 comes from the fifth or ninth row, so the cell in the third row cannot be a 7. It is now down to a 5 and a 6."
- **Unchanged:** explain, all `wrong_*`.
- **Answer unchanged:** erase 7 from R3C1.
- **Checked:** row places for 7: row 2 {C2,C9}, row 5 {C1,C2}, row 9 {C1,C9}; exactly two arrangements exist (A and B); R3C1 is the only other 7 note in columns 1, 2, 9; R2C1 holds a given 1.

## 10. Simple Chains

**Cannot see:** why these four 1s are linked when row 6 and column 2 hold other 1s, which cells are on the same side, and why the answer cell is hit.

| Step | New text | Highlight |
|:--:|----------|-----------|
| 1 | Follow the 1. The ninth column has only two places for it, so exactly one of these is a 1. | Frame: column 9. A: R6C9, R7C9. Pills: 1 |
| 2 | The bottom-right box also has only two places for a 1. That links a third cell. | Frame: box 9. A: R6C9, R7C9, R9C7. Pills: 1 |
| 3 | The bottom row has only two places for a 1. That links a fourth cell. | Frame: row 9. A: R6C9, R7C9, R9C7, R9C2. Pills: 1 |
| 4 | Along the chain the cells take turns, A and B. Either every A is a 1, or every B is. | Frames: column 9, box 9, row 9. A: R6C9, R9C7. B: R7C9, R9C2. Letters A/B. Pills: 1 |
| 5 | Now check cell X. It shares the sixth row with an A at the end of the chain. | Dashed: row 6. A/B as step 4. X: R6C2. Pills: 1 in X and R6C9 |
| 6 | X also shares the second column with a B at the other end of the chain. | Dashed: column 2. A/B, X. Pills: 1 in X and R9C2 |
| 7 | That row and column are not links (more 1s there). But X sees a 1 either way: it is not 1. | Dashed: row 6, column 2. A/B, X. Pills: 1 in X, R6C9, R9C2 |

- **During your turn:** only the A/B cells and their letters. X, frames and the pill in R6C2 are removed, so the player has to recall the cell (open question 1).
- **Changed explain card 2:** "Mark the chain's cells A and B in turn. One whole letter is true and the other false, though you cannot tell which yet. A cell outside the chain that sees both an A and a B can never be a 1, so erase it."
- **Unchanged:** explain card 1, `prompt` (still correct: the other crossing of those ends is already filled), `success`, all `wrong_*`.
- **Answer unchanged:** erase 1 from R6C2.
- **Checked:** exactly two places for 1 in column 9 (R6C9, R7C9), box 9 (R7C9, R9C7) and row 9 (R9C7, R9C2); no further two-place unit joins the chain; row 6 and column 2 have four places each; R6C2 is the only cell with a 1 that sees both an A and a B.

---

## Data format (brief, no code)

Replace `pattern_caption` with a `steps` list in each lesson file. Keep `pattern` (the existing tests compare it with the detector) and keep `answer`.

| Field (per step) | Content |
|------------------|---------|
| `text` | The caption (translation key, English) |
| `units` | List of `{ "unit": "C9", "style": "frame" or "dashed" }`; R, C, B plus 1-9 |
| `groups` | List of `{ "style": "a", "b" or "x", "label": "P" (optional), "cells": [0-80] }` |
| `candidates` | `{ "cell", "digit" }` pills, as today |
| `claims` | Facts the test checks, never shown to the player |

Lesson level: optional `turn_view` (same fields without text or claims) for "during your turn"; absent means keep the last step.

Claim types needed: `places` (a unit's cells for a digit are exactly these), `notes` (a cell's notes), `values` (placed digits, in a unit or cell), `empty_cells` (of a unit), `arrangements` (the only ways to place the digit in given units), `sees` (two cells share a unit; or the listed cells are the only ones seeing all of a set).

Tests: every framed or dashed unit must be named by a claim in that step, every claim must be true on the board, and cell/unit ids must be valid. The screen only draws the data: no per-technique code. The board needs unit frames, the three cell styles and the letter badge.

## Decisions (user, 2026-11-29)

1. Text, highlights and mark styles (solid / dashed / double borders plus letters): approved as written.
2. Simple Chains: cell X is hidden during the player's turn.
3. Pencil notes are shown during the explain cards too.
4. No blue selection tint during explain and pattern steps.
5. Not raised for a decision, so left as proposed: the "notes already erased" intro is on Naked Triple only; no Back button.
