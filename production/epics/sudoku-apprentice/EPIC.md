# Epic: Sudoku Apprentice

> **Brief**: `design/game-brief.md`
> **Tier**: minimal (the brief's build order is the plan; no GDD, ADR or sprint plan)

## Goal
A Duolingo-style sudoku course: learn each technique on a hand-built board, then drill it on puzzles that can only be cracked with it, from naked singles up to chains and fish.

## Scope (the brief's MVP)
1. Board with pencil-mark candidates and tap-to-place input
2. Technique detector
3. Puzzle set per technique
4. Lesson flow
5. Practice mode
6. Skill path of about 10 techniques
7. Local progress save

Out of scope: accounts/cloud, multiplayer, ads, daily challenges, variants, localization.

## Order
Technique detector first (riskiest), then puzzle set, board UI, lesson flow, practice mode, skill path, save.

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | Technique detector | Logic | Ready | N/A |
| 002 | Puzzle set per technique | Logic | Ready | N/A |
| 003 | Board with candidates | UI | Ready | N/A |
| 004 | Lesson flow | UI | Ready | N/A |
| 005 | Practice mode | Integration | Ready | N/A |
| 006 | Skill path and unlocks | UI | Ready | N/A |
| 007 | Local progress save | Integration | Ready | N/A |
| 008 | Practice fixes | UI | Ready | N/A |
| 009 | Path touch handling and polish | UI | Ready | N/A |
| 010 | Show XP and streak | UI | Ready | N/A |
| 011 | Keyboard control on desktop | UI | Ready | N/A |
| 012 | Export and save hardening | Integration | Ready | N/A |
| 013 | Startup and progress robustness | Integration | Complete | N/A |
| 014 | Practice hints use pencil notes | Logic | Complete | N/A |
| 015 | Gamepad support | UI | Complete | N/A |
| 016 | Test suite cleanup | Logic | Complete | N/A |
| 017 | Prototype docs and web evidence | Config/Data | Complete | N/A |
| 018 | Android export and app-lifecycle check | Integration | Complete | N/A |
| 019 | Language foundation and settings store | Integration | Ready | N/A |
| 020 | Settings page with language selector | UI | Ready | N/A |
| 021 | Brazilian Portuguese translation | UI | Ready | N/A |
| 022 | Puzzle generator and grader (offline tool) | Logic | Ready | N/A |
| 023 | Expanded puzzle pool | Config/Data | Ready | N/A |
| 024 | Daily challenge | Integration | Ready | N/A |
| 025 | Puzzle packs | Integration | Ready | N/A |
| 026 | Solver engine with step explanations | Logic | Ready | N/A |
| 027 | Solver screen | UI | Ready | N/A |
| 028 | Picture import — prototype and go/no-go | Integration | Ready | N/A |
| 029 | Picture import on the solver screen | UI | Ready | N/A |
| 030 | Picture import robustness and missing checks | Integration | Ready | N/A |
| 031 | Solver engine cleanup | Logic | Ready | N/A |
| 032 | Solver screen polish and layout checks | UI | Ready | N/A |
| 033 | Shared UI style helper and small UI fixes | UI | Ready | N/A |
| 034 | Puzzle generator cleanup | Logic | Ready | N/A |
| 035 | Test and export reliability | Integration | Ready | N/A |
| 036 | Real-device checks | Integration | Ready | N/A |
| 037 | pt_BR review and template refresh | Config/Data | Ready | N/A |
| 038 | App icon | Visual/Feel | Ready | N/A |
| 039 | Camera capture for picture import | UI | Ready | N/A |
| 040 | Spot-the-technique drills replace lesson practice puzzles | Logic + UI | Ready | N/A |
| 041 | Lessons show why the technique works | UI | Ready | N/A |
| 042 | Shared palette with blue and white main colors | UI | Ready | N/A |
| 043 | Bottom tab bar and winding lesson path | UI | Ready | N/A |
| 044 | Dark mode | UI | Ready | N/A |
| 045 | Sideways pictures are never read as a wrong puzzle | Logic | Ready | N/A |
| 046 | Text size setting | UI | Ready | N/A |
