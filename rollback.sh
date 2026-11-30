#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
ADB="${ADB:-${ANDROID_HOME:-$HOME/Android/Sdk}/platform-tools/adb}"
[[ -x "$ADB" ]] || { echo "ADB missing at $ADB" >&2; exit 1; }
SERIAL=""
if (($#)); then
    [[ "$1" == --serial && $# == 2 ]] || { echo "Usage: $0 [--serial DEVICE]" >&2; exit 2; }
    SERIAL="$2"
fi
if [[ -z "$SERIAL" ]]; then
    devices_output="$("$ADB" devices -l)" || { echo "ADB unavailable." >&2; exit 1; }
    mapfile -t devices < <(printf '%s\n' "$devices_output" | awk 'NR>1 && $2=="device" {print $1}')
    ((${#devices[@]} == 1)) || { echo "Connect one authorized device or use --serial." >&2; exit 1; }
    SERIAL="${devices[0]}"
fi
adb() { "$ADB" -s "$SERIAL" "$@"; }
[[ "$(adb get-state 2>/dev/null || true)" == device ]] || { echo "Device $SERIAL is not authorized." >&2; exit 1; }
STATE_DIR="${READEROS_STATE_DIR:-$HOME/.local/state/readeros-simple}"
SAFE_SERIAL="$(printf %s "$SERIAL" | tr -c 'A-Za-z0-9._-' '_')"
LEDGER="$STATE_DIR/cleanup-$SAFE_SERIAL/changed-packages.txt"
if [[ -s "$LEDGER" ]]; then
    echo "Restoring opt-in cleanup changes before removing ReaderOS..."
    ./cleanup.sh restore --serial "$SERIAL" || {
        echo "Cleanup restore is incomplete. Retry ./cleanup.sh restore --serial $SERIAL, then rollback." >&2
        exit 1
    }
fi
echo "Select your previous Home app in Settings > Apps > Default apps > Home app."
echo "Removing only com.readeros.simple while retaining its app data (-k). KOReader and /Books are untouched."
if adb shell pm path com.readeros.simple 2>/dev/null | tr -d '\r' | grep -q '^package:'; then
    result="$(adb shell cmd package uninstall -k --user 0 com.readeros.simple 2>&1)" || { echo "ReaderOS uninstall failed: $result" >&2; exit 1; }
fi
if adb shell pm path com.readeros.simple 2>/dev/null | tr -d '\r' | grep -q '^package:'; then
    echo "ReaderOS still appears installed; check adb shell pm path com.readeros.simple." >&2
    exit 1
fi
STATE="$STATE_DIR/$SAFE_SERIAL.state"
[[ ! -f "$STATE" ]] || mv "$STATE" "$STATE.rolled-back"
echo "Rollback verified. KOReader, its history, and books were not modified."
