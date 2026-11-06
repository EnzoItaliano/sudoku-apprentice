#!/usr/bin/env bash
# PROTOTYPE - NOT FOR PRODUCTION (story 028). Runs the benchmark on the Android emulator.
# Builds a throwaway standalone Godot project in <work dir> (never inside prototypes/, where
# a project.godot would hide the folder from the main project), exports a debug x86_64 APK
# from it, runs it on AVD sudoku_test, saves the report, uninstalls, shuts the emulator down.
# Usage: android_bench.sh <work dir> [results file]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="${1:?usage: android_bench.sh <work dir> [results file]}"
OUT="${2:-$HERE/results/emulator.txt}"
GODOT="${GODOT:-$HOME/Documentos/Godot/Godot_v4.7.2-stable_linux.x86_64}"
SDK="$HOME/Android/Sdk"
ADB="$SDK/platform-tools/adb"
PKG=io.github.enzoitaliano.pictureimportbench
PROJECT="$WORK/bench_project"
export JAVA_HOME="$HOME/Android/jdk-17" ANDROID_SDK_ROOT="$SDK" ANDROID_AVD_HOME="$HOME/.android/avd"

rm -rf "$PROJECT"
mkdir -p "$PROJECT/assets"
cp "$HERE/recognizer.gd" "$HERE/benchmark.gd" "$HERE/benchmark.tscn" "$PROJECT/"
cp "$HERE/assets/classifier_weights.json" "$PROJECT/assets/"
cp "$HERE/assets/glyphs.png" "$PROJECT/assets/glyphs.png.bin"
# Pictures get a .bin suffix: Godot would otherwise import them and not ship the raw file.
# recognizer.gd's read_bytes() falls back to <path>.bin.
(cd "$HERE" && find samples -path samples/rejects -prune -o -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) -print) | while read -r f; do
	mkdir -p "$PROJECT/$(dirname "$f")"
	cp "$HERE/$f" "$PROJECT/$f.bin"
done
mkdir -p "$PROJECT/samples"
# The app takes no arguments, so photos join the one manifest it reads.
python3 - "$HERE/samples" "$PROJECT/samples/manifest.json" <<'PY'
import json, sys
samples = json.load(open(sys.argv[1] + "/manifest.json"))["samples"]
for photo in json.load(open(sys.argv[1] + "/photos/manifest.json"))["samples"]:
    photo["file"] = "photos/" + photo["file"]
    samples.append(photo)
json.dump({"samples": samples}, open(sys.argv[2], "w"))
PY

cat > "$PROJECT/project.godot" <<'CFG'
config_version=5

[application]
config/name="Picture Import Bench"
run/main_scene="res://benchmark.tscn"
config/features=PackedStringArray("4.7", "GL Compatibility")

[display]
window/handheld/orientation=1

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
CFG

cat > "$PROJECT/export_presets.cfg" <<CFG
[preset.0]
name="Android"
platform="Android"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="*.json,*.bin"
exclude_filter=""
export_path="bench.apk"
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]
gradle_build/use_gradle_build=false
package/unique_name="$PKG"
package/name="Picture Import Bench"
architectures/arm64-v8a=false
architectures/armeabi-v7a=false
architectures/x86_64=true
screen/immersive_mode=true
CFG

# The export refuses to run while the editor setting java_sdk_path is empty (JAVA_HOME is not
# enough), so Godot gets a private copy of the editor settings with it filled in. The user's
# own ~/.config/godot is not touched.
mkdir -p "$WORK/xdg_config/godot"
sed "s|^export/android/java_sdk_path = .*|export/android/java_sdk_path = \"$JAVA_HOME\"|" "$HOME/.config/godot/editor_settings-4.7.tres" > "$WORK/xdg_config/godot/editor_settings-4.7.tres"
export XDG_CONFIG_HOME="$WORK/xdg_config"

"$GODOT" --headless --path "$PROJECT" --import 2>&1 | tail -1
"$GODOT" --headless --path "$PROJECT" --export-debug "Android" "$PROJECT/bench.apk" 2>&1 | grep -v -E '^\s*$|progress|^\[' | tail -15
ls -la "$PROJECT/bench.apk"

cleanup() { "$ADB" uninstall "$PKG" >/dev/null 2>&1 || true; "$ADB" emu kill >/dev/null 2>&1 || true; }
trap cleanup EXIT
"$SDK/emulator/emulator" -avd sudoku_test -no-audio -no-boot-anim -no-snapshot -gpu host -no-window > "$WORK/emulator.log" 2>&1 &
"$ADB" wait-for-device
until [ "$("$ADB" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; do sleep 3; done
echo "booted: $("$ADB" shell getprop ro.product.cpu.abi | tr -d '\r') Android $("$ADB" shell getprop ro.build.version.release | tr -d '\r')"
"$ADB" install -r "$PROJECT/bench.apk"
"$ADB" logcat -c
"$ADB" shell am start -n "$PKG/com.godot.game.GodotAppLauncher"
for _ in $(seq 1 200); do
	"$ADB" logcat -d -s godot:I | grep -q BENCH_DONE && break
	sleep 3
done
"$ADB" logcat -d -s godot:V godot:I godot:E > "$WORK/logcat.txt"
"$ADB" shell run-as "$PKG" cat files/results.txt > "$OUT"
wc -l "$OUT"
