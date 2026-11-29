# Game Brief: Sudoku Apprentice

**One-sentence pitch:** A Duolingo-style sudoku course: learn each technique on a hand-built board, then drill it on puzzles that can only be cracked with it, from naked singles up to chains and fish.

## Core loop
- Pick the next lesson on the skill path
- Watch the technique taught on a hand-built board (pattern highlighted, then a guided step)
- Practice it by spotting the technique in 5 mid-solve boards; hints point to the pattern
- Earn XP and keep the streak; the next technique unlocks

## Player goal & fail state — what "working" looks like
- Goal: master the full technique ladder, basic to advanced, and solve puzzles using each one unaided.
- Fail state: no hard fail. Mistakes cost hearts, and at zero the lesson restarts. A session is complete when a lesson's practice drills are done.

## MVP — what must exist to be the game
1. Board with pencil-mark candidates and tap-to-place input
2. Technique detector: finds the next logical step and names the technique it needs
3. Puzzle set per technique: puzzles solvable only up to that technique (curated or generated)
4. Lesson flow: explain on a hand-built board, highlight the pattern, then a guided step
5. Practice mode: spot-the-technique drills on mid-solve boards, with hints and hearts
6. Skill path of about 10 techniques, basic to advanced, with unlocks
7. Local progress save: XP, streak, completed lessons
8. Settings page to choose the language (English, Brazilian Portuguese); the choice is remembered
9. Daily challenge: one puzzle per day at the player's current level; solving it gives XP and counts toward the streak
10. Puzzle packs: themed sets of puzzles, playable any time and unlocked by progress
11. Offline solver: enter a puzzle (typed, pasted, or from a picture if feasible offline) and see the solution step by step, with an explanation for each step

## Out of scope — not building this
- Accounts, cloud sync, multiplayer, leaderboards
- Ads and monetization
- Sudoku variants (killer, 16x16, etc.)
- Languages other than English and Brazilian Portuguese (more can be added later)
- Cloud-based picture recognition (everything stays offline)

## Build order
1. Technique detector (the riskiest part: if it can't grade a puzzle by required technique, nothing else works)
2. Puzzle set per technique
3. Board UI with candidates
4. Lesson flow, then practice mode
5. Skill path and unlocks
6. Progress save
7. Settings and language (English, Brazilian Portuguese)
8. More puzzles through an offline generator, then daily challenge and puzzle packs
9. Offline solver with step-by-step explanations; picture import as a prototype first

---
**Who it's for / what they feel:** casual sudoku players stuck at "medium" who want to feel themselves getting smarter in 5-minute sittings.

**Art & audio direction:** clean and friendly, with blue and white as the main colors; bold highlights that show the pattern; soft success sounds.

**Reference game:** Duolingo, keeping the short lesson, hearts and streak loop on one subject; no social features or shop.
