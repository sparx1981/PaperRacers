#!/bin/bash
# Installs Godot's Android build template in android/ (not kept in git) and adds what this game needs:
# the newer tools Google Play Billing and Play ask for, the two classes PadMotor (shakes a controller and hears it) and
# Album (puts photos in the gallery), and the small library with which PadMotor can start a controller afresh.
# Run once per checkout, and again after changing tools/pad_motor. Needs clang, lld and unzip.
#   tools/setup_android_build.sh [android_source.zip]
set -e
cd "$(dirname "$0")/.."
ver=4.4.1.stable
zip=${1:-$HOME/.local/share/godot/export_templates/$ver/android_source.zip}
[ -f "$zip" ] || { echo "Missing $zip (install the Godot $ver export templates)"; exit 1; }
rm -rf android/build
mkdir -p android/build
unzip -q "$zip" -d android/build
echo "$ver" > android/.build_version
touch android/build/.gdignore
sed -i "s/androidGradlePlugin: '[0-9.]*'/androidGradlePlugin: '8.13.2'/; s/compileSdk         : [0-9]*/compileSdk         : 36/; s/targetSdk          : [0-9]*/targetSdk          : 36/; s/buildTools         : '[0-9.]*'/buildTools         : '35.0.0'/; s/kotlinVersion      : '[0-9.]*'/kotlinVersion      : '2.2.21'/" android/build/config.gradle
# The template insists on JDK 17; a newer JDK builds the same Java 17 code.
sed -i 's/if (JavaVersion.current() != versions.javaVersion) {/if (false) {/' android/build/build.gradle
sed -i 's/gradle-8.2-bin.zip/gradle-8.14.3-bin.zip/' android/build/gradle/wrapper/gradle-wrapper.properties
# Apps that target Android 16 no longer get the old Back call Godot 4.4 listens for: this switches it back on.
sed -i 's/android:appCategory="game"/android:appCategory="game"\n        android:enableOnBackInvokedCallback="false"/' android/build/AndroidManifest.xml
grep -q enableOnBackInvokedCallback android/build/AndroidManifest.xml || { echo "Could not patch the Back setting"; exit 1; }
mkdir -p android/build/src/com/paperracers
cp -r tools/pad_motor/src/com/paperracers/pad android/build/src/com/paperracers/
for kind in debug release; do
	mkdir -p "android/build/libs/$kind/arm64-v8a"
	clang --target=aarch64-linux-android24 -O2 -fPIC -shared -nostdlib -fuse-ld=lld -Wl,-soname,libpadwake.so -Wl,--hash-style=both \
		-Wl,-z,max-page-size=16384 -Wl,--strip-all -o "android/build/libs/$kind/arm64-v8a/libpadwake.so" tools/pad_motor/src/padwake.c
done
echo "Android build template $ver installed"
