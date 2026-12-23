#!/bin/bash
# Makes build/template/android_debug.apk and android_release.apk: Godot's own export templates with two small classes added,
# PadMotor, which shakes a controller and hears it, and Album, which puts photos in the gallery, and a very small library with which it can start one afresh. The preset
# "Android with controller motors" in export_presets.cfg uses them. Needs javac, clang and lld.
#   tools/pad_motor/build.sh <android.jar> <r8.jar> [folder of Godot's export templates]
set -e
here=$(cd "$(dirname "$0")" && pwd); root=$(cd "$here/../.." && pwd)
android=$1; r8=$2; from=${3:-$HOME/.local/share/godot/export_templates/4.4.1.stable}
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir -p "$work/classes" "$work/dex" "$root/build/template"
javac -nowarn -source 8 -target 8 -cp "$android" -d "$work/classes" "$here"/src/com/paperracers/pad/*.java 2>&1 | grep -v "^Picked\|warning" || true
java -cp "$r8" com.android.tools.r8.D8 --min-api 24 --lib "$android" --output "$work/dex" $(find "$work/classes" -name '*.class') 2>&1 | grep -v "^Picked" || true
mkdir -p "$work/lib/arm64-v8a"
clang --target=aarch64-linux-android24 -O2 -fPIC -shared -nostdlib -fuse-ld=lld -Wl,-soname,libpadwake.so -Wl,--hash-style=both \
	-Wl,-z,max-page-size=16384 -Wl,--strip-all -o "$work/lib/arm64-v8a/libpadwake.so" "$here/src/padwake.c"
for kind in debug release; do
	to="$root/build/template/android_$kind.apk"
	cp "$from/android_$kind.apk" "$to"
	n=2; while unzip -l "$to" "classes$n.dex" > /dev/null 2>&1; do n=$((n + 1)); done
	cp "$work/dex/classes.dex" "$work/classes$n.dex"
	(cd "$work" && zip -q "$to" "classes$n.dex" && zip -q -0 "$to" lib/arm64-v8a/libpadwake.so)
	echo "$to: added classes$n.dex, $(stat -c %s "$work/classes$n.dex") bytes"
done
