#!/bin/bash
# Builds build/PaperRacers-<version>.apk and makes sure nothing is missing from it.
#   tools/build_apk.sh <godot>
# Needs build/template, made by tools/pad_motor/build.sh.
set -eo pipefail
cd "$(dirname "$0")/.."
godot=$1
version=$(grep -m1 '^config/version=' project.godot | cut -d'"' -f2)
apk=build/PaperRacers-$version.apk
[ -f build/template/android_debug.apk ] || { echo "No build/template: run tools/pad_motor/build.sh first"; exit 1; }
"$godot" --headless --path . --export-debug Android "$apk" > build/export.log 2>&1 || { tail -20 build/export.log; exit 1; }
have=$(unzip -p "$apk" 'classes*.dex' | strings)
for what in com/paperracers/pad/PadMotor com/paperracers/pad/Album; do
	grep -q "$what" <<< "$have" || { echo "MISSING from $apk: $what"; exit 1; }
done
list=$(unzip -l "$apk")
grep -q 'lib/arm64-v8a/libpadwake.so' <<< "$list" || { echo "MISSING from $apk: libpadwake.so"; exit 1; }
made=$(unzip -p "$apk" assets/project.binary | strings)
grep -q pad_motor <<< "$made" || { echo "MISSING from $apk: the pad_motor feature"; exit 1; }
echo "$apk is complete, $(stat -c %s "$apk") bytes"
