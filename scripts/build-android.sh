#!/usr/bin/env bash
# Builds the Android app (APK and AAB) with the Tauri CLI.
# Needs the Android SDK and NDK (ANDROID_HOME and NDK_HOME set).
# Arguments go to `cargo tauri android build`, e.g. `--apk --target aarch64`.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! cargo tauri --version &> /dev/null; then
    echo "[*] Installing tauri-cli..."
    cargo install tauri-cli --version "^2" --locked
fi

# Generated once, then committed with the app.
if [ ! -d crates/desktop/gen/android ]; then
    echo "[*] Generating the Android project in crates/desktop/gen/android..."
    cargo tauri android init
fi

cargo tauri android build "$@"
echo "[+] Android build complete: crates/desktop/gen/android/app/build/outputs/"
