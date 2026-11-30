#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT
export MOCK_STATE="$fixture/device" ADB="$PWD/tests/mock-adb.sh"
export READEROS_STATE_DIR="$fixture/records"
mkdir -p "$MOCK_STATE"
printf '%s\n' com.google.android.youtube > "$MOCK_STATE/disabled"
if MOCK_USER=10 ./cleanup.sh apply >"$fixture/user.log" 2>&1; then
    echo 'Secondary user cleanup was accepted' >&2; exit 1
fi
grep -q 'Only Android user 0 is supported' "$fixture/user.log"
MOCK_MODEL=OTHER ./cleanup.sh preview > "$fixture/other.log"
grep -q 'No verified cleanup profile' "$fixture/other.log"
[[ ! -f "$READEROS_STATE_DIR/cleanup-MOCK123/changed-packages.txt" ]]
./cleanup.sh preview > "$fixture/preview.log"
grep -q 'com.google.android.apps.youtube.music' "$fixture/preview.log"
if grep -q 'Proposed.*com.google.android.apps.books' "$fixture/preview.log"; then
    echo 'Supported Play Books reader proposed for cleanup' >&2; exit 1
fi
grep -q 'SKIP com.google.android.youtube (already disabled' "$fixture/preview.log"
printf 'DISABLE\n' | ./cleanup.sh apply > "$fixture/apply.log"
ledger="$READEROS_STATE_DIR/cleanup-MOCK123/changed-packages.txt"
[[ "$(cat "$ledger")" == com.google.android.apps.youtube.music ]]
grep -Fxq com.google.android.apps.youtube.music "$MOCK_STATE/disabled"
./cleanup.sh restore > "$fixture/restore.log"
[[ ! -s "$ledger" ]]
grep -Fxq com.google.android.youtube "$MOCK_STATE/disabled"
! grep -Fxq com.google.android.apps.books "$MOCK_STATE/disabled"
[[ "$(wc -l < "$MOCK_STATE/disabled")" == 1 ]]
printf 'DISABLE\n' | ./cleanup.sh apply > "$fixture/reapply.log"
touch "$MOCK_STATE/readeros"
./rollback.sh > "$fixture/rollback.log"
[[ ! -s "$ledger" && ! -f "$MOCK_STATE/readeros" ]]
grep -Fxq com.google.android.youtube "$MOCK_STATE/disabled"
echo 'Cleanup checks: PASS (device guard, preview, changed-only ledger, restore, integrated rollback)'
