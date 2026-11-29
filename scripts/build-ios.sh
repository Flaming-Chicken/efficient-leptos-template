#!/usr/bin/env bash
# Builds the iOS app (IPA) with the Tauri CLI. Needs macOS with Xcode.
# Arguments go to `cargo tauri ios build`, e.g. `--target aarch64-sim`.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ "$(uname -s)" != "Darwin" ]; then
    echo "[!] iOS builds need macOS with Xcode." >&2
    exit 1
fi

if ! cargo tauri --version &> /dev/null; then
    echo "[*] Installing tauri-cli..."
    cargo install tauri-cli --version "^2" --locked
fi

# Generated once, then committed with the app.
if [ ! -d crates/desktop/gen/apple ]; then
    echo "[*] Generating the Xcode project in crates/desktop/gen/apple..."
    cargo tauri ios init
fi

cargo tauri ios build "$@"
echo "[+] iOS build complete: crates/desktop/gen/apple/build/"
