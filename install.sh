#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
JDK="${JAVA_HOME:-$HOME/Applications/android-studio/jbr}"
[[ -d "$JDK/bin" ]] && export PATH="$JDK/bin:$PATH"
ADB="${ADB:-$SDK/platform-tools/adb}"
AAPT="${AAPT:-$SDK/build-tools/36.0.0/aapt}"
APKSIGNER="${APKSIGNER:-$SDK/build-tools/36.0.0/apksigner}"
APP="dist/ReaderOS-Simple-v1.0.apk"
CHECKSUM="dist/ReaderOS-Simple-v1.0.sha256"
KOREADER_APK=""
SERIAL=""
OPEN_SETTINGS=1
fail() { echo "ERROR: $*" >&2; exit 1; }
usage() { echo "Usage: $0 [--serial DEVICE] [--koreader ORIGINAL_KOREADER_APK] [--no-open-settings]"; }
while (($#)); do
    case "$1" in
        --serial) (($# >= 2)) || fail "--serial needs a device ID."; SERIAL="$2"; shift 2;;
        --koreader) (($# >= 2)) || fail "--koreader needs an APK path."; KOREADER_APK="$2"; shift 2;;
        --no-open-settings) OPEN_SETTINGS=0; shift;;
        -h|--help) usage; exit 0;;
        *) usage >&2; fail "Unknown option: $1";;
    esac
done
[[ -x "$ADB" ]] || fail "ADB missing at $ADB. Install Android SDK platform-tools or set ADB."
[[ -x "$AAPT" && -x "$APKSIGNER" ]] || fail "Android build-tools 36.0.0 missing. Set ANDROID_HOME, AAPT, and APKSIGNER."
command -v java >/dev/null 2>&1 || fail "Java is required by apksigner. Install a JDK or set JAVA_HOME."
[[ -f "$APP" ]] || fail "ReaderOS APK missing at $APP. Run ./build.sh first."
[[ -f "$CHECKSUM" ]] || fail "ReaderOS checksum missing at $CHECKSUM. Run ./build.sh first."
sha256sum -c "$CHECKSUM" >/dev/null || fail "ReaderOS APK checksum mismatch. Re-extract the kit or rebuild; nothing installed."
if [[ -z "$SERIAL" ]]; then
    devices_output="$("$ADB" devices -l)" || fail "ADB cannot start. Check USB connection and ADB server access."
    mapfile -t devices < <(printf '%s\n' "$devices_output" | awk 'NR>1 && $2=="device" {print $1}')
    if ((${#devices[@]} != 1)); then
        printf '%s\n' "$devices_output" >&2
        fail "Connect one authorized tablet, accept its USB debugging prompt, or pass --serial DEVICE."
    fi
    SERIAL="${devices[0]}"
fi
adb() { "$ADB" -s "$SERIAL" "$@"; }
[[ "$(adb get-state 2>/dev/null || true)" == device ]] || fail "Device $SERIAL is offline or unauthorized. Check adb devices -l and the tablet prompt."
API="$(adb shell getprop ro.build.version.sdk | tr -d '\r\n')"
[[ "$API" =~ ^[0-9]+$ ]] && ((API >= 30)) || fail "Android 11 (API 30) or newer required; device reports API $API."
ABIS="$(adb shell getprop ro.product.cpu.abilist | tr -d '\r\n')"
[[ -n "$ABIS" ]] || ABIS="$(adb shell getprop ro.product.cpu.abi | tr -d '\r\n')"
MODEL="$(adb shell getprop ro.product.model | tr -d '\r\n')"
package_name() { "$AAPT" dump badging "$1" | sed -n "s/^package: name='\([^']*\)'.*/\1/p" | head -1; }
verify_apk() {
    local file="$1" expected="$2" actual min_sdk
    [[ -f "$file" ]] || fail "APK not found: $file"
    actual="$(package_name "$file")" || fail "Cannot read APK identity: $file"
    [[ "$actual" == "$expected" ]] || fail "Wrong APK package in $file: expected $expected, found $actual."
    min_sdk="$("$AAPT" dump badging "$file" | sed -n "s/^sdkVersion:'\([0-9]*\)'.*/\1/p" | head -1)"
    [[ "$min_sdk" =~ ^[0-9]+$ ]] && ((min_sdk <= API)) || fail "APK $file requires a newer Android version than API $API."
    "$APKSIGNER" verify "$file" >/dev/null 2>&1 || fail "APK signature verification failed: $file. Download a fresh signed copy."
}
verify_apk "$APP" com.readeros.simple
readeros_cert="$("$APKSIGNER" verify --print-certs "$APP" 2>/dev/null | sed -n 's/^Signer #1 certificate SHA-256 digest: //p')"
[[ "$readeros_cert" == 3b44b8ad1bb6019b45c5fc379fa62672475c1cf6e41a15edc46dab988a0a8632 ]] ||
    fail "ReaderOS APK has an unfamiliar signing certificate. Re-extract the official kit; nothing installed."
if [[ -n "$KOREADER_APK" ]]; then verify_apk "$KOREADER_APK" org.koreader.launcher; fi
package_installed() {
    adb shell pm list packages --user 0 2>/dev/null | tr -d '\r' | grep -Fx "package:$1" >/dev/null
}
if package_installed org.koreader.launcher; then
    echo "KOReader already installed; leaving its APK and reading data unchanged."
else
    if [[ -n "$KOREADER_APK" ]]; then
        native="$("$AAPT" dump badging "$KOREADER_APK" | sed -n 's/^native-code: //p')"
        compatible=0
        if [[ -n "$native" ]]; then
            IFS=, read -ra device_abis <<< "$ABIS"
            for abi in "${device_abis[@]}"; do
                [[ "$native" == *"'$abi'"* ]] && compatible=1
            done
        fi
        ((compatible)) || fail "KOReader APK has no native library for device ABI(s) $ABIS. Obtain the matching original KOReader APK."
        echo "Installing original KOReader APK on $MODEL ($ABIS) because --koreader was supplied..."
        if ! result="$(adb install "$KOREADER_APK" 2>&1)"; then
            fail "KOReader install failed: $result. Check storage space and APK compatibility; no app data was removed."
        fi
        package_installed org.koreader.launcher || fail "ADB reported KOReader installation, but package is absent. Check adb shell pm path org.koreader.launcher."
    else
        echo "KOReader is not installed. ReaderOS can use another supported reader; KOReader is recommended for local EPUB/PDF books."
    fi
fi
if package_installed com.readeros.simple; then echo "Updating the existing ReaderOS app in place."; fi
if ! result="$(adb install -r "$APP" 2>&1)"; then
    fail "ReaderOS install failed: $result. If signatures differ, use the original ReaderOS signing key; do not uninstall while preserving app settings."
fi
package_installed com.readeros.simple || fail "ADB reported ReaderOS installation, but package is absent. Check adb shell pm path com.readeros.simple."
installed_version="$(adb shell dumpsys package com.readeros.simple | tr -d '\r' | sed -n 's/.*versionCode=\([0-9]*\).*/\1/p' | sed -n '1p')"
[[ "$installed_version" == 8 ]] || fail "ReaderOS package exists but version code is $installed_version, expected 8. Check adb shell dumpsys package com.readeros.simple."
STATE_DIR="${READEROS_STATE_DIR:-$HOME/.local/state/readeros-simple}"
mkdir -p "$STATE_DIR"
STATE="$STATE_DIR/$(printf %s "$SERIAL" | tr -c 'A-Za-z0-9._-' '_').state"
{
    printf 'serial=%s\nmodel=%s\nandroid_api=%s\n' "$SERIAL" "$MODEL" "$API"
    printf 'installed_at=%s\napp_sha256=%s\n' "$(date -u +%FT%TZ)" "$(sha256sum "$APP" | awk '{print $1}')"
} > "$STATE"
echo "Verified: ReaderOS v1.0 (version code 8) is installed on $MODEL ($SERIAL)."
disabled_packages="$(adb shell pm list packages -d --user 0 | tr -d '\r')"
reader_status() {
    local label="$1" url="$2"; shift 2
    local name
    for name in "$@"; do
        if package_installed "$name"; then
            if grep -Fxq "package:$name" <<< "$disabled_packages"; then
                echo "  $label: installed but disabled ($name); enable it in Android app settings."
            else
                echo "  $label: installed ($name)."
            fi
            return
        fi
    done
    echo "  $label: not installed. Official source: $url"
}
echo "Supported readers:"
reader_status 'KOReader (recommended for local EPUB/PDF)' 'https://github.com/koreader/koreader/releases' org.koreader.launcher
reader_status 'Amazon Kindle' 'https://play.google.com/store/apps/details?id=com.amazon.kindle' com.amazon.kindle
reader_status 'Libby' 'https://play.google.com/store/apps/details?id=com.overdrive.mobile.android.libby' com.overdrive.mobile.android.libby
reader_status 'Google Play Books' 'https://play.google.com/store/apps/details?id=com.google.android.apps.books' com.google.android.apps.books
reader_status 'Moon+ Reader' 'https://play.google.com/store/apps/details?id=com.flyersoft.moonreader' com.flyersoft.moonreaderp com.flyersoft.moonreader
echo "On the tablet: Settings > Apps > Default apps > Home app > ReaderOS. Press Home to check."
if ((OPEN_SETTINGS)); then
    adb shell am start -a android.settings.HOME_SETTINGS >/dev/null 2>&1 || echo "Could not open Home settings automatically; use the path above."
fi
echo "In ReaderOS Settings, select an installed preferred reader and optional favorites."
echo "For local books, install KOReader if needed, open it once, grant its requested file access, and browse /Books."
echo "For Send Books, tap it in ReaderOS, allow ReaderOS all-files access, return, and tap again."
echo "If transfer is denied, reading still works; change the permission in Android Settings."
echo "Installation record: $STATE"
