#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Builds the iOS app (IPA) with the Tauri CLI. Needs macOS with Xcode.
.DESCRIPTION
    Generates the Xcode project in crates/desktop/gen/apple on first run; commit it with the app.
    Arguments go to `cargo tauri ios build`.
.EXAMPLE
    ./scripts/build-ios.ps1 --target aarch64-sim
#>
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")

if (-not $IsMacOS) {
    Write-Error "iOS builds need macOS with Xcode."
    exit 1
}

cargo tauri --version *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "[*] Installing tauri-cli..."
    cargo install tauri-cli --version "^2" --locked
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

if (-not (Test-Path "crates/desktop/gen/apple")) {
    Write-Host "[*] Generating the Xcode project in crates/desktop/gen/apple..."
    cargo tauri ios init
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

cargo tauri ios build @args
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host "[+] iOS build complete: crates/desktop/gen/apple/build/"
