# Android setup on Linux (no root needed)

Set up 2026-11-05 on this machine (Linux, Godot 4.7.2). Everything lives under `~/Android`,
so nothing here touches the system or needs `sudo`. The Windows Android Studio install cannot be
reused: its SDK and JDK are Windows programs.

## What is installed

| Piece | Where | Version |
|---|---|---|
| JDK (Temurin) | `~/Android/jdk-17` | 17.0.21 |
| Android command-line tools | `~/Android/Sdk/cmdline-tools/latest` | 23.0 |
| Platform-tools (adb) | `~/Android/Sdk/platform-tools` | 37.0.1 |
| Build-tools (apksigner, zipalign) | `~/Android/Sdk/build-tools/35.0.1` | 35.0.1 |
| Debug keystore | `~/.local/share/godot/keystores/debug.keystore` | alias `androiddebugkey`, password `android` |

Downloads were checked against their published checksums. Google's Android SDK licence was
accepted by the user. No Android platform (`platforms;android-NN`), NDK or CMake is installed:
the project exports with Godot's prebuilt template (`gradle_build/use_gradle_build=false`),
which needs only the pieces above.

## Godot settings

`~/.config/godot/editor_settings-4.7.tres` (Editor > Editor Settings > Export > Android):

```
export/android/java_sdk_path = "/home/enzoitaliano/Android/jdk-17"
export/android/android_sdk_path = "/home/enzoitaliano/Android/Sdk"
export/android/debug_keystore = "/home/enzoitaliano/.local/share/godot/keystores/debug.keystore"
export/android/debug_keystore_pass = "android"
```

The editor writes this file when it closes. If the editor was open while these were set, close it
and check the values again (a backup of the earlier file is next to it:
`editor_settings-4.7.tres.bak-story018`).

## Project settings the Android export needs (done in story 018)

- `rendering/textures/vram_compression/import_etc2_astc` = true (Godot refuses to export without it).
- `rendering/renderer/rendering_method.mobile` = `gl_compatibility` (matches the desktop renderer; the
  default mobile renderer is Vulkan).
- Android preset: `package/unique_name` = `io.github.enzoitaliano.sudokuapprentice`.
- Both presets: `exclude_filter` = `addons/*, tests/*, prototypes/*, reports/*, build/*, docs/*,
  production/*, design/*`, otherwise the test addon and prototypes ship in the app.
  `export_presets.cfg` is gitignored, so re-apply these on a fresh checkout.
- Not done: the app has no icon (`application/config/icon`), so the export logs an error and uses the
  engine default.

## Export and install

```
mkdir -p build/android
godot --headless --path . --export-debug "Android" build/android/sudoku-apprentice.apk
```

The `cannot connect to daemon at tcp:5037` line is adb starting its server; it is harmless.

To try it on a phone: enable Developer options and USB debugging, plug it in, accept the prompt on
the phone, then:

```
~/Android/Sdk/platform-tools/adb devices
~/Android/Sdk/platform-tools/adb install -r build/android/sudoku-apprentice.apk
```

(or send the APK to the phone and open it there, allowing installs from that source).

## What story 018 should check on the device

- Starts in portrait and loads every data file (techniques, lessons, puzzles, practice, rewards).
- Progress survives closing and reopening the app.
- Whether pause, focus-out and close notifications fire and save (they are unobserved so far).

Record only what was actually seen, in `docs/export-notes.md`.

## Signed release build (story 036)

The release key is outside the project and must never be committed:

| File | What it is |
|---|---|
| `~/Android/keys/sudoku-apprentice-release.keystore` | PKCS12 keystore, RSA 4096, alias `sudoku-apprentice` |
| `~/Android/keys/sudoku-apprentice-release.password` | its password (readable by the owner only) |

**Back up both.** An update to an installed or published app must be signed with the same key; if it
is lost, users have to uninstall, which erases their progress.

Godot reads the key from environment variables, so no password goes into `export_presets.cfg`:

```
K=$HOME/Android/keys
GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$K/sudoku-apprentice-release.keystore \
GODOT_ANDROID_KEYSTORE_RELEASE_USER=sudoku-apprentice \
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat $K/sudoku-apprentice-release.password)" \
godot --headless --path . --export-release "Android" build/android/sudoku-apprentice-release.apk
```

Check the signature with `~/Android/Sdk/build-tools/35.0.1/apksigner verify --print-certs <apk>`
(`JAVA_HOME` must point at the JDK). It should show `CN=Sudoku Apprentice`.

A release cannot be installed over a debug build (different key): uninstall first, which erases the
app's save. On the Xiaomi phone, `adb install` of a new package shows a prompt on the phone that
must be accepted quickly, or it fails with `INSTALL_FAILED_USER_RESTRICTED`.

## Emulator (optional, used in story 018)

Installed: `emulator` and `system-images;android-35;google_apis;x86_64` (about 2 GB). Virtual phone `sudoku_test`
(Pixel 6 profile), created with `avdmanager`. An x86_64 emulator needs `architectures/x86_64=true` in the
Android preset for a separate test build (set it back to false for the shipping arm64 build). Run it
with the host GPU; the software renderer cannot run the game's canvas shader:

```
export ANDROID_AVD_HOME=$HOME/.android/avd ANDROID_SDK_ROOT=$HOME/Android/Sdk
~/Android/Sdk/emulator/emulator -avd sudoku_test -no-audio -no-boot-anim -no-snapshot -gpu host -no-window &
~/Android/Sdk/platform-tools/adb install -r build/android/sudoku-apprentice-emulator.apk
~/Android/Sdk/platform-tools/adb shell am start -n io.github.enzoitaliano.sudokuapprentice/com.godot.game.GodotAppLauncher
~/Android/Sdk/platform-tools/adb exec-out screencap -p > shot.png
~/Android/Sdk/platform-tools/adb emu kill
```

The save file can be read with `adb shell run-as io.github.enzoitaliano.sudokuapprentice cat files/progress.json`
(debug builds only). Android shows a one-time "Viewing full screen" notice on the first launch; tap Got it.

## Redoing the install on another machine

```
JDK 17 (any vendor), then:
sdkmanager --sdk_root=$HOME/Android/Sdk "platform-tools" "build-tools;35.0.1"
keytool -keyalg RSA -genkeypair -alias androiddebugkey -keypass android \
  -keystore ~/.local/share/godot/keystores/debug.keystore -storepass android \
  -dname "CN=Android Debug,O=Android,C=US" -validity 9999 -deststoretype pkcs12
```

`sdkmanager` needs `JAVA_HOME` pointing at the JDK, and `--sdk_root` set to the SDK folder.
It prints a deprecation notice about the newer `android` tool; it still works.
