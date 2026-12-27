#!/bin/bash
# Builds build/PaperRacers-<version>.apk (the test build) or, with "release", the signed build/PaperRacers-<version>.aab
# for Google Play, and makes sure nothing is missing from it.
#   tools/build_apk.sh <godot> [release]
# Needs android/build, made by tools/setup_android_build.sh. A release also needs the upload key, which is never in the
# project: GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD.
set -eo pipefail
cd "$(dirname "$0")/.."
godot=$1
version=$(grep -m1 '^config/version=' project.godot | cut -d'"' -f2)
[ -d android/build ] || { echo "No android/build: run tools/setup_android_build.sh first"; exit 1; }
mkdir -p build
if [ "$2" = release ]; then
	: "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?set the upload keystore path}"
	: "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?set the key alias}"
	: "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?set the key password}"
	out=build/PaperRacers-$version.aab; how=--export-release; root=base/
	cp export_presets.cfg build/export_presets.bak
	trap 'cp build/export_presets.bak export_presets.cfg' EXIT
	sed -i 's#gradle_build/export_format=0#gradle_build/export_format=1#' export_presets.cfg
else
	out=build/PaperRacers-$version.apk; how=--export-debug; root=
fi
rm -f "$out"
"$godot" --headless --path . $how Android "$out" > build/export.log 2>&1 || { tail -30 build/export.log; exit 1; }
[ -s "$out" ] || { tail -30 build/export.log; exit 1; }
have=$(unzip -p "$out" "${root}*classes*.dex" "*classes*.dex" 2>/dev/null | strings || true)
for what in com/paperracers/pad/PadMotor com/paperracers/pad/Album com/android/billingclient GodotGooglePlayBilling; do
	grep -q "$what" <<< "$have" || { echo "MISSING from $out: $what"; exit 1; }
done
list=$(unzip -l "$out")
grep -q "${root}lib/arm64-v8a/libpadwake.so" <<< "$list" || { echo "MISSING from $out: libpadwake.so"; exit 1; }
made=$(unzip -p "$out" "*assets/project.binary" | strings)
grep -q pad_motor <<< "$made" || { echo "MISSING from $out: the pad_motor feature"; exit 1; }
echo "$out is complete, $(stat -c %s "$out") bytes"
