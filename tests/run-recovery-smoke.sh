#!/usr/bin/env bash
# Isolated host-only recovery flow. This does not emulate Android package-manager semantics.
set -euo pipefail
cd "$(dirname "$0")/.."
fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT
export MOCK_STATE="$fixture/device" ADB="$PWD/tests/mock-adb.sh"
export AAPT="${ANDROID_HOME:-$HOME/Android/Sdk}/build-tools/36.0.0/aapt"
export APKSIGNER="${ANDROID_HOME:-$HOME/Android/Sdk}/build-tools/36.0.0/apksigner"
export READEROS_STATE_DIR="$fixture/records"
mkdir -p "$MOCK_STATE"
touch "$MOCK_STATE/koreader" "$MOCK_STATE/book.epub"
state="$READEROS_STATE_DIR/MOCK123.state"
ledger="$READEROS_STATE_DIR/cleanup-MOCK123/changed-packages.txt"

if MOCK_MULTIPLE_DEVICES=1 ./install.sh --no-open-settings > "$fixture/multiple.log" 2>&1; then
    echo 'Installer chose a device without explicit serial' >&2; exit 1
fi
grep -q 'pass --serial DEVICE' "$fixture/multiple.log"
MOCK_MULTIPLE_DEVICES=1 ./install.sh --serial MOCK123 --no-open-settings > "$fixture/explicit.log"
[[ -f "$MOCK_STATE/readeros" ]]
./rollback.sh > "$fixture/reset.log"

# A failed fresh install must not create a success record or change reader files.
if MOCK_FAIL_INSTALL=1 ./install.sh --no-open-settings > "$fixture/fresh-fail.log" 2>&1; then
    echo 'Failed fresh install reported success' >&2; exit 1
fi
grep -q 'ReaderOS install failed' "$fixture/fresh-fail.log"
[[ ! -f "$MOCK_STATE/readeros" && ! -e "$state" ]]

./install.sh --no-open-settings > "$fixture/fresh.log"
[[ -f "$MOCK_STATE/readeros" && -f "$state" ]]
printf 'preferred=koreader\n' > "$MOCK_STATE/readeros-data"
if MOCK_FAIL_INSTALL=1 ./install.sh --no-open-settings > "$fixture/upgrade-fail.log" 2>&1; then
    echo 'Failed upgrade reported success' >&2; exit 1
fi
[[ -f "$MOCK_STATE/readeros" && -f "$MOCK_STATE/readeros-data" && -f "$state" ]]
./install.sh --no-open-settings > "$fixture/upgrade.log"
[[ "$(cat "$MOCK_STATE/readeros-version")" == 8 ]]
[[ "$(cat "$MOCK_STATE/readeros-data")" == preferred=koreader ]]

after_list="$($ADB -s MOCK123 shell pm list packages --user 0)"
grep -Fxq 'package:com.android.launcher3' <<< "$after_list"
./cleanup.sh restore > "$fixture/no-ledger.log"
grep -q 'No ReaderOS cleanup changes recorded' "$fixture/no-ledger.log"
mkdir -p "$(dirname "$ledger")"
printf 'com.google.android.apps.youtube.music\n' > "$ledger"
printf 'com.google.android.youtube\ncom.google.android.apps.youtube.music\n' > "$MOCK_STATE/disabled"
if MOCK_FAIL_ENABLE=1 ./rollback.sh > "$fixture/restore-fail.log" 2>&1; then
    echo 'Rollback proceeded despite failed cleanup restoration' >&2; exit 1
fi
[[ -f "$MOCK_STATE/readeros" && -s "$ledger" ]]
./rollback.sh > "$fixture/rollback.log"
[[ ! -f "$MOCK_STATE/readeros" && -f "$MOCK_STATE/readeros-data" ]]
[[ ! -s "$ledger" && ! -f "$state" && -f "$state.rolled-back" ]]
grep -Fxq com.google.android.youtube "$MOCK_STATE/disabled"
! grep -Fxq com.google.android.apps.youtube.music "$MOCK_STATE/disabled"
[[ -f "$MOCK_STATE/koreader" && -f "$MOCK_STATE/book.epub" ]]
./rollback.sh > "$fixture/repeated.log"
[[ -f "$MOCK_STATE/readeros-data" && -f "$MOCK_STATE/koreader" ]]

# Reinstalling an earlier same-signer APK after -k is modeled only here.
$ADB -s MOCK123 install -r dist/ReaderOS-Simple-v0.3.apk > "$fixture/older.log"
[[ "$(cat "$MOCK_STATE/readeros-version")" == 4 ]]
[[ -f "$MOCK_STATE/readeros-data" ]]
./install.sh --no-open-settings > "$fixture/return-to-stable.log"
if MOCK_FAIL_UNINSTALL=1 ./rollback.sh > "$fixture/uninstall-fail.log" 2>&1; then
    echo 'Failed uninstall reported rollback success' >&2; exit 1
fi
[[ -f "$MOCK_STATE/readeros" && -f "$state" ]]
rm "$state" # Simulate interruption after install but before the host record is written.
./rollback.sh > "$fixture/missing-record.log"
[[ ! -f "$MOCK_STATE/readeros" && -f "$MOCK_STATE/readeros-data" ]]
grep -Fxq 'package:com.android.launcher3' < <($ADB -s MOCK123 shell pm list packages --user 0)
echo 'Recovery mock checks: PASS (fresh/upgrade failure, retained data, cleanup retry, repeated/missing-record rollback, older-build reinstall; Android runtime not tested)'
