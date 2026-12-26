#!/usr/bin/env bash
# Build a debug-only SDK instrumentation helper inside a disposable CI runner.
# No product APK modification, no external packages or user data.
set -euo pipefail
sdk="${ANDROID_SDK_ROOT:-$ANDROID_HOME}"
androidJar="$sdk/platforms/android-35/android.jar"
if [ ! -f "$androidJar" ]; then sdkmanager "platforms;android-35" "build-tools;35.0.0" >/dev/null; fi
tools="$(find "$sdk/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)"
test -x "$tools/aapt2"; test -x "$tools/d8"; test -x "$tools/apksigner"
src="motion-parity/reference/android-helper"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
mkdir -p "$temp/classes" "$temp/dex"
javac -source 8 -target 8 -cp "$androidJar" -d "$temp/classes" "$src/CaptureInstrumentation.java"
jar cf "$temp/classes.jar" -C "$temp/classes" .
"$tools/d8" --min-api 23 --lib "$androidJar" --output "$temp/dex" "$temp/classes.jar"
"$tools/aapt2" link -o "$temp/unsigned.apk" --manifest "$src/AndroidManifest.xml" -I "$androidJar" --min-sdk-version 23 --target-sdk-version 35
zip -q -j "$temp/unsigned.apk" "$temp/dex/classes.dex"
"$tools/zipalign" -f 4 "$temp/unsigned.apk" "$temp/aligned.apk"
keytool -genkeypair -keystore "$temp/debug.jks" -storepass android -alias span-capture -keypass android -dname "CN=Span CI Debug" -validity 2 -keyalg RSA -keysize 2048 -noprompt >/dev/null 2>&1
"$tools/apksigner" sign --ks "$temp/debug.jks" --ks-pass pass:android --key-pass pass:android "$temp/aligned.apk"
"$tools/apksigner" verify "$temp/aligned.apk"
adb install -r "$temp/aligned.apk"
adb shell pm list instrumentation | grep 'dev.span.nativecapture/'
