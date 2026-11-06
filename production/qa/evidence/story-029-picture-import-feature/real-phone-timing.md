# Real-phone timing (story 029)

**Date**: 2026-11-06
**Phone**: Xiaomi 15T Pro, reported by the user (adb reports model 2506BPN68G, Android 16)
**Build**: `build/android/sudoku-apprentice.apk`, debug, arm64, sha256 `9df3d22015d4d64540e4ab5418ec71c3111bff162cf2059dff11a671e0dc0686`
**Target**: under 2 seconds from choosing a full-size photo to the correction step

**Result, stopwatch timed by the user**: all four reads under the target.

| Read | Time | Wrong cells (user's count) |
|---|---:|---:|
| First, after a force-close | 0.97 s | 2 |
| Second | 0.96 s | 1 |
| Third | 0.83 s | 2 |
| Fourth | 0.83 s | 0 |

Each read used a different photo, so the wrong-cell counts are per photo. The user reports that all the wrong cells were marked in yellow as unsure. The photos' sizes were not recorded.

The earlier "under 2 seconds" report was the app starting and is not part of this result.

The app's log on the phone (`adb logcat -s 'godot:*'`) shows no errors, only the expected testing-mode warning from `unlock_all_for_testing`. The log doesn't show the reads themselves.
