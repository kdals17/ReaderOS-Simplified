#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT
export MOCK_STATE="$fixture/device" ADB="$PWD/tests/mock-adb.sh"
export AAPT="${ANDROID_HOME:-$HOME/Android/Sdk}/build-tools/36.0.0/aapt"
export APKSIGNER="${ANDROID_HOME:-$HOME/Android/Sdk}/build-tools/36.0.0/apksigner"
export READEROS_STATE_DIR="$fixture/records"
mkdir -p "$MOCK_STATE"
if MOCK_API=29 ./install.sh --no-open-settings >"$fixture/old-android.log" 2>&1; then
    echo 'Android 10 was accepted' >&2; exit 1
fi
grep -q 'Android 11' "$fixture/old-android.log"
MOCK_NO_READERS=1 ./install.sh --no-open-settings >"$fixture/no-reader.log"
grep -q 'KOReader is not installed' "$fixture/no-reader.log"
[[ -f "$MOCK_STATE/readeros" && ! -f "$MOCK_STATE/koreader" ]]
grep -q 'Amazon Kindle: not installed' "$fixture/no-reader.log"
grep -q 'Google Play Books: not installed' "$fixture/no-reader.log"
if ./install.sh --no-open-settings --koreader dist/ReaderOS-Simple-v1.0.apk >"$fixture/wrong.log" 2>&1; then
    echo 'Wrong KOReader package was accepted' >&2; exit 1
fi
grep -q 'Wrong APK package' "$fixture/wrong.log"
KOREADER="$PWD/../core-dev/koreader-android-x86_64-v2026.07.2-352-g55471ca_2026-11-23.apk"
if MOCK_ABIS=arm64-v8a ./install.sh --no-open-settings --koreader "$KOREADER" >"$fixture/abi.log" 2>&1; then
    echo 'Incompatible KOReader ABI was accepted' >&2; exit 1
fi
grep -q 'no native library for device ABI' "$fixture/abi.log"
./install.sh --no-open-settings --koreader "$KOREADER" >"$fixture/install.log"
[[ -f "$MOCK_STATE/readeros" && -f "$MOCK_STATE/koreader" ]]
grep -q 'Verified: ReaderOS v1.0' "$fixture/install.log"
grep -q 'KOReader (recommended for local EPUB/PDF): installed' "$fixture/install.log"
./install.sh --no-open-settings >"$fixture/update.log"
grep -q 'KOReader already installed' "$fixture/update.log"
./rollback.sh >"$fixture/rollback.log"
[[ ! -f "$MOCK_STATE/readeros" && -f "$MOCK_STATE/koreader" ]]
echo 'Installer checks: PASS (no-reader install, Android/ABI guards, KOReader consent, inventory, update, rollback)'
