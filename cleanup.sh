#!/usr/bin/env bash
# Opt-in, device-specific, per-user package cleanup. Never called by install.sh.
set -euo pipefail
cd "$(dirname "$0")"
MODE="${1:-}"
[[ "$MODE" == inventory || "$MODE" == preview || "$MODE" == apply || "$MODE" == restore ]] || {
    echo "Usage: $0 inventory|preview|apply|restore [--serial DEVICE]" >&2; exit 2;
}
shift
SERIAL=""
if (($#)); then
    [[ "$1" == --serial && $# == 2 ]] || { echo "Usage: $0 $MODE [--serial DEVICE]" >&2; exit 2; }
    SERIAL="$2"
fi
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
ADB="${ADB:-$SDK/platform-tools/adb}"
[[ -x "$ADB" ]] || { echo "ADB missing at $ADB" >&2; exit 1; }
if [[ -z "$SERIAL" ]]; then
    devices_output="$("$ADB" devices -l)" || { echo "ADB unavailable." >&2; exit 1; }
    mapfile -t devices < <(printf '%s\n' "$devices_output" | awk 'NR>1 && $2=="device" {print $1}')
    ((${#devices[@]} == 1)) || { echo "Connect one authorized device or use --serial." >&2; exit 1; }
    SERIAL="${devices[0]}"
fi
adb() { "$ADB" -s "$SERIAL" "$@"; }
[[ "$(adb get-state 2>/dev/null || true)" == device ]] || { echo "Device $SERIAL is not authorized." >&2; exit 1; }
MODEL="$(adb shell getprop ro.product.model | tr -d '\r\n')"
DEVICE="$(adb shell getprop ro.product.device | tr -d '\r\n')"
RELEASE="$(adb shell getprop ro.build.version.release | tr -d '\r\n')"
USER_ID="$(adb shell am get-current-user | tr -d '\r\n')"
[[ "$USER_ID" == 0 ]] || { echo "Only Android user 0 is supported; current user is $USER_ID. Nothing changed." >&2; exit 1; }
STATE_DIR="${READEROS_STATE_DIR:-$HOME/.local/state/readeros-simple}"
DIR="$STATE_DIR/cleanup-$(printf %s "$SERIAL" | tr -c 'A-Za-z0-9._-' '_')"
LEDGER="$DIR/changed-packages.txt"
mkdir -p "$DIR"
if [[ "$MODE" == restore ]]; then
    [[ -s "$LEDGER" ]] || { echo "No ReaderOS cleanup changes recorded for $SERIAL."; exit 0; }
    remaining="$(mktemp "$DIR/.remaining-XXXXXX")"
    trap 'rm -f "$remaining"' EXIT
    while IFS= read -r pkg; do
        [[ -n "$pkg" ]] || continue
        if adb shell pm enable --user 0 "$pkg" >/dev/null 2>&1 &&
            ! adb shell pm list packages -d --user 0 | tr -d '\r' | grep -Fxq "package:$pkg"; then
            echo "RESTORED $pkg"
        else
            echo "Could not verify restoration of $pkg; retaining it in the ledger." >&2
            printf '%s\n' "$pkg" >> "$remaining"
        fi
    done < "$LEDGER"
    mv "$remaining" "$LEDGER"
    [[ ! -s "$LEDGER" ]] || exit 1
    echo "Cleanup restoration verified."
    exit 0
fi
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
ALL="$DIR/inventory-$STAMP.txt"
SYSTEM="$DIR/system-$STAMP.txt"
DISABLED="$DIR/disabled-$STAMP.txt"
adb shell pm list packages --user 0 | tr -d '\r' > "$ALL"
adb shell pm list packages -s --user 0 | tr -d '\r' > "$SYSTEM"
adb shell pm list packages -d --user 0 | tr -d '\r' > "$DISABLED"
printf 'Device: %s / %s / Android %s / user %s\n' "$MODEL" "$DEVICE" "$RELEASE" "$USER_ID"
echo "Inventory: $ALL"
echo "System apps: $SYSTEM"
echo "Already disabled: $DISABLED"
if [[ "$MODE" == inventory ]]; then exit 0; fi
if [[ "$MODEL" != 100135924 || "$DEVICE" != mid7021_mq || "$RELEASE" != 14 ]]; then
    echo "No verified cleanup profile for this device. Nothing will be disabled."
    [[ "$MODE" == preview ]] && exit 0 || exit 1
fi
PROFILE="cleanup-allowlist-100135924.txt"
mapfile -t allowlist < <(sed '/^#/d; /^[[:space:]]*$/d' "$PROFILE")
proposed=()
for pkg in "${allowlist[@]}"; do
    [[ "$pkg" =~ ^[a-zA-Z0-9_.]+$ ]] || { echo "Invalid allowlist entry: $pkg" >&2; exit 1; }
    case "$pkg" in
        com.google.android.apps.youtube.music|com.google.android.youtube|com.google.android.play.games|com.google.android.videos) ;;
        *) echo "Package is outside the verified device-specific set: $pkg" >&2; exit 1;;
    esac
    case "$pkg" in
        com.android.*|com.google.android.gms*|com.google.android.permissioncontroller*|com.readeros.*|org.koreader.*)
            echo "Protected package in allowlist: $pkg" >&2; exit 1;;
    esac
    if ! grep -Fxq "package:$pkg" "$SYSTEM"; then
        echo "SKIP $pkg (not an installed system app)"
    elif grep -Fxq "package:$pkg" "$DISABLED"; then
        echo "SKIP $pkg (already disabled; will not be recorded or restored)"
    elif [[ -f "$LEDGER" ]] && grep -Fxq "$pkg" "$LEDGER"; then
        echo "SKIP $pkg (already in cleanup ledger)"
    else
        proposed+=("$pkg")
    fi
done
if ((${#proposed[@]} == 0)); then echo "No safe changes proposed."; exit 0; fi
printf '\nProposed per-user disables (%d):\n' "${#proposed[@]}"
printf '  %s\n' "${proposed[@]}"
echo "Original launcher, Settings, System UI, installer, networking, accessibility, and KOReader are untouched."
echo "Restore with: ./cleanup.sh restore --serial $SERIAL"
if [[ "$MODE" == preview ]]; then exit 0; fi
read -r -p 'Type DISABLE to apply exactly these changes: ' answer
[[ "$answer" == DISABLE ]] || { echo "Cancelled. Nothing changed."; exit 0; }
touch "$LEDGER"
for pkg in "${proposed[@]}"; do
    # Journal before the ADB call, so an interrupted run still has a restore record.
    printf '%s\n' "$pkg" >> "$LEDGER"
    if adb shell pm disable-user --user 0 "$pkg" >/dev/null 2>&1 &&
        adb shell pm list packages -d --user 0 | tr -d '\r' | grep -Fxq "package:$pkg"; then
        echo "DISABLED $pkg"
    else
        echo "Could not verify $pkg; ledger retained so restore can safely re-enable it." >&2
    fi
done
echo "Recorded attempted changes in $LEDGER. Run ./cleanup.sh restore to undo."
