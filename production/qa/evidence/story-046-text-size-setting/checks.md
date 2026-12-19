# Story 046 checks

**Date**: 2026-12-19. Desktop windows at 540x960 (the compositor widened them to about 942x1018), text size Largest (150%), real app scene, `en` and `pt_BR`.

| Criterion | Result |
|---|---|
| Mock-up approved before building | Done: user approved whole-interface scaling at 100 / 115 / 130 / 150% (`mockup.html`) |
| Sizes, default, remembered, applies at once | Done: `settings_text_size_test.gd` (6 tests); Settings shows the group, `pt_BR-04b-settings-bottom.png` |
| Nothing clipped or overlapping at Largest, `en` and `pt_BR` | Done after a fix: lesson, practice and drill showed the board over the text; those pages now scroll and the board keeps its size. Screens: `{en,pt_BR}-01` to `-11` |
| Touch drag scrolls, never enters a digit | Done in code and tests (`solver_touch_scroll_test.gd`); a real finger drag is **not** checked: the headless window cannot take touch input |
| Keyboard selection stays visible | Done: `test_keyboard_selection_scrolls_the_cell_into_view` |
| Import controls leave at least half the screen | Done: the pinned panel takes about a quarter of the height at Largest (`en-07`, `en-08`) |
| Real phone: sizes, scrolling, digit entry | **Not done**: left for the user |
| Translatable text | Done: 6 new entries in `en.pot` and `pt_BR.po` |
