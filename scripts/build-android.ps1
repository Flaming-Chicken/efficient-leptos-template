#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Builds the Android app (APK and AAB) with the Tauri CLI.
.DESCRIPTION
    Needs the Android SDK and NDK (ANDROID_HOME and NDK_HOME set). Generates the Android
    project in crates/desktop/gen/android on first run; commit it with the app.
    Arguments go to `cargo tauri android build`.
.EXAMPLE
    ./scripts/build-android.ps1 --apk --target aarch64
#>
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")

cargo tauri --version *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "[*] Installing tauri-cli..."
    cargo install tauri-cli --version "^2" --locked
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

if (-not (Test-Path "crates/desktop/gen/android")) {
    Write-Host "[*] Generating the Android project in crates/desktop/gen/android..."
    cargo tauri android init
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

cargo tauri android build @args
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host "[+] Android build complete: crates/desktop/gen/android/app/build/outputs/"
