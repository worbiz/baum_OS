#!/usr/bin/env bash
set -euo pipefail
# Builds Android APKs for arm64-v8a, armeabi-v7a, x86_64.
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
export ANDROID_HOME="${ANDROID_HOME:?set ANDROID SDK path}"
export JAVA_HOME="${JAVA_HOME:?set JDK 17/21}"

# Place pinned engine binaries per ABI before build:
# app-android/src/main/jniLibs/<abi>/libffmpeg.so
# app-android/src/main/jniLibs/<abi>/libffprobe.so
# app-android/src/main/jniLibs/<abi>/libpython.so (if using python runtime)
# app-android/src/main/jniLibs/<abi>/libytdlp.so (or bundle ytdlp as asset)

cd "$ROOT"
./gradlew :app-android:assembleRelease
mkdir -p dist/android
cp app-android/build/outputs/apk/release/*.apk dist/android/ || true
echo "APKs in dist/android (ABIs: arm64-v8a, armeabi-v7a, x86_64). Sign before distribution."
