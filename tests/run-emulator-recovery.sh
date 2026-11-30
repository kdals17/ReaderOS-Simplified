#!/usr/bin/env bash
# REL-100 Android runtime recovery test. Never accepts a physical-device serial.
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
SERIAL="" AVD="" KOREADER=""
usage() { echo "Usage: $0 --serial emulator-NNNN --avd AVD_NAME --koreader ORIGINAL_X86_64_APK"; }
fail() { echo "FAIL [$STEP]: $*" >&2; exit 1; }
STEP=arguments
while (($#)); do
    case "$1" in
        --serial) (($# >= 2)) || fail '--serial needs a value'; SERIAL="$2"; shift 2;;
        --avd) (($# >= 2)) || fail '--avd needs a value'; AVD="$2"; shift 2;;
        --koreader) (($# >= 2)) || fail '--koreader needs an APK path'; KOREADER="$2"; shift 2;;
        *) usage >&2; fail "unknown argument: $1";;
    esac
done
[[ "$SERIAL" =~ ^emulator-[0-9]+$ && "$SERIAL" != 592424212179755 ]] || fail 'explicit emulator serial required; physical devices are forbidden'
[[ -n "$AVD" && -f "$KOREADER" ]] || { usage >&2; fail 'AVD name and original KOReader APK are required'; }
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
JDK="${JAVA_HOME:-$HOME/Applications/android-studio/jbr}"
ADB="${ADB:-$SDK/platform-tools/adb}"
AAPT="${AAPT:-$SDK/build-tools/36.0.0/aapt}"
APKSIGNER="${APKSIGNER:-$SDK/build-tools/36.0.0/apksigner}"
ZIPALIGN="$SDK/build-tools/36.0.0/zipalign"
PLATFORM="$SDK/platforms/android-37.0/android.jar"
for tool in "$ADB" "$AAPT" "$APKSIGNER" "$ZIPALIGN" "$JDK/bin/keytool"; do
    [[ -x "$tool" ]] || fail "missing host tool: $tool"
done
[[ -f "$PLATFORM" ]] || fail "missing Android platform: $PLATFORM"
export PATH="$JDK/bin:$PATH"
APP=dist/ReaderOS-Simple-v1.0-RC3.apk
[[ -f "$APP" ]] || fail "preserved RC3 APK missing: $APP"
sha256sum -c dist/ReaderOS-Simple-v1.0-RC3.sha256 >/dev/null || fail 'RC3 checksum failed'
"$APKSIGNER" verify "$APP" >/dev/null 2>&1 || fail 'RC3 APK signature failed'
cert="$("$APKSIGNER" verify --print-certs "$APP" 2>/dev/null | sed -n 's/^Signer #1 certificate SHA-256 digest: //p')"
[[ "$cert" == 3b44b8ad1bb6019b45c5fc379fa62672475c1cf6e41a15edc46dab988a0a8632 ]] || fail 'RC3 signer differs from release identity'
[[ "$("$AAPT" dump badging "$KOREADER" | sed -n "s/^package: name='\([^']*\)'.*/\1/p" | head -1)" == org.koreader.launcher ]] || fail 'KOReader APK has the wrong package identity'
[[ "$("$AAPT" dump badging "$KOREADER" | sed -n 's/^native-code: //p')" == *"'x86_64'"* ]] || fail 'KOReader APK does not include x86_64'
"$APKSIGNER" verify "$KOREADER" >/dev/null 2>&1 || fail 'KOReader APK signature failed'

adb() { "$ADB" -s "$SERIAL" "$@"; }
STEP=identity
[[ "$(adb get-state 2>/dev/null || true)" == device ]] || fail 'emulator is not authorized or online'
[[ "$(adb shell getprop ro.kernel.qemu | tr -d '\r\n')" == 1 ]] || fail 'target does not report Android emulator hardware'
[[ "$(adb shell getprop ro.build.version.sdk | tr -d '\r\n')" == 37 ]] || fail 'target is not API 37'
[[ "$(adb shell getprop sys.boot_completed | tr -d '\r\n')" == 1 ]] || fail 'emulator has not finished booting'
[[ "$(adb shell am get-current-user | tr -d '\r\n')" == 0 ]] || fail 'test requires Android user 0'
avd_response="$(adb emu avd name | tr -d '\r')" || fail 'could not read AVD identity'
grep -Fxq "$AVD" <<< "$avd_response" || fail "AVD identity mismatch: expected $AVD, got $avd_response"
[[ "$AVD" == Medium_Phone_API_37.0_2 ]] || fail 'this harness is restricted to the disposable REL-100 AVD'
if adb shell pm path com.readeros.simple | tr -d '\r' | grep -q '^package:'; then
    fail 'ReaderOS is already installed; use a clean disposable AVD'
fi

mkdir -p test-results
RESULTS="$(mktemp -d "test-results/REL100-emulator-$(date -u +%Y%m%dT%H%M%SZ)-XXXXXX")"
export READEROS_STATE_DIR="$RESULTS/host-state"
mkdir -p "$READEROS_STATE_DIR"
printf 'serial=%s\navd=%s\napi=37\ncert=%s\n' "$SERIAL" "$AVD" "$cert" > "$RESULTS/identity.txt"
VALIDATED=1
ORIGINAL_HOME=""
FIXTURES_INSTALLED=0
home_query() { adb shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME | tr -d '\r'; }
capture() {
    adb shell pm list packages --user 0 > "$RESULTS/packages-$1.txt" 2>&1 || true
    adb shell pm list packages -d --user 0 > "$RESULTS/disabled-$1.txt" 2>&1 || true
    home_query > "$RESULTS/home-$1.txt" 2>&1 || true
    adb shell dumpsys activity activities > "$RESULTS/activity-$1.txt" 2>&1 || true
    adb logcat -d -v time -t 1200 > "$RESULTS/logcat-$1.txt" 2>&1 || true
}
on_exit() {
    local code="$1"
    trap - EXIT
    if [[ "${VALIDATED:-0}" == 1 ]]; then
        capture final
        if [[ "$code" != 0 ]]; then
            printf 'FAIL at %s (exit %s)\n' "$STEP" "$code" > "$RESULTS/RESULT.txt"
            if [[ -n "$ORIGINAL_HOME" ]]; then adb shell cmd package set-home-activity "$ORIGINAL_HOME" >/dev/null 2>&1 || true; fi
            if [[ "$FIXTURES_INSTALLED" == 1 ]]; then
                adb shell pm enable --user 0 com.readeros.rel100.recorded >/dev/null 2>&1 || true
                adb shell pm enable --user 0 com.readeros.rel100.preexisting >/dev/null 2>&1 || true
                adb uninstall com.readeros.rel100.recorded >/dev/null 2>&1 || true
                adb uninstall com.readeros.rel100.preexisting >/dev/null 2>&1 || true
            fi
        fi
        echo "REL-100 device evidence: $PWD/$RESULTS"
    fi
    exit "$code"
}
trap 'on_exit $?' EXIT
STEP=original-home
capture before
ORIGINAL_HOME="$(grep -Eo '[A-Za-z0-9_.]+/[A-Za-z0-9_.$]+' "$RESULTS/home-before.txt" | tail -1 || true)"
[[ -n "$ORIGINAL_HOME" && "$ORIGINAL_HOME" != *ResolverActivity* && "$ORIGINAL_HOME" != com.readeros.simple/* ]] || fail 'original Home is unresolved; set a stock launcher as Home before testing'
ORIGINAL_PACKAGE="${ORIGINAL_HOME%%/*}"
printf '%s\n' "$ORIGINAL_HOME" > "$RESULTS/original-home.txt"

STEP=fresh-install
ADB="$ADB" ./install.sh --serial "$SERIAL" --koreader "$KOREADER" --no-open-settings > "$RESULTS/install.txt" 2>&1 || fail 'RC3 install failed; see install.txt'
adb shell pm path com.readeros.simple | tr -d '\r' | grep -q '^package:' || fail 'ReaderOS package absent after install'
adb shell dumpsys package com.readeros.simple > "$RESULTS/package-readeros.txt"
grep -q 'versionCode=7' "$RESULTS/package-readeros.txt" || fail 'ReaderOS version code is not 7'
STEP=home-candidate
adb shell cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.HOME > "$RESULTS/home-candidates.txt" 2>&1 || fail 'HOME query failed'
grep -q 'com.readeros.simple.*HomeActivity' "$RESULTS/home-candidates.txt" || fail 'ReaderOS is not a HOME candidate'
adb shell cmd package set-home-activity com.readeros.simple/.HomeActivity > "$RESULTS/set-home.txt" 2>&1 || fail 'could not set ReaderOS as Home'
home_query > "$RESULTS/home-readeros.txt"
grep -q 'com.readeros.simple.*HomeActivity' "$RESULTS/home-readeros.txt" || fail 'ReaderOS did not resolve as default Home'
adb shell input keyevent KEYCODE_HOME

ui_dump() {
    adb shell uiautomator dump /sdcard/readeros-rel100-ui.xml >/dev/null 2>&1 || fail 'uiautomator dump failed'
    adb exec-out cat /sdcard/readeros-rel100-ui.xml > "$RESULTS/ui-$1.xml" || fail 'cannot read UI dump'
}
tap_element() {
    local name="$1" xy attempt
    for attempt in 1 2 3 4; do
        ui_dump "$attempt"
        if xy="$(python3 tests/rel100-ui.py bounds "$RESULTS/ui-$attempt.xml" "$name" 2>/dev/null)"; then
            adb shell input tap $xy
            return 0
        fi
        adb shell input swipe 320 730 320 280 250
    done
    fail "UI element not found: $name"
}
favorite_state() {
    local label="Favorite shortcut for KOReader" attempt
    for attempt in 1 2 3; do
        ui_dump "favorite-$attempt"
        if python3 tests/rel100-ui.py checked "$RESULTS/ui-favorite-$attempt.xml" "$label" 2>/dev/null; then return 0; fi
        sleep 1
    done
    fail 'KOReader favorite control is unavailable'
}
STEP=preference-write
tap_element 'ReaderOS Settings'
sleep 1
ui_dump settings-before
xy="$(python3 tests/rel100-ui.py bounds "$RESULTS/ui-settings-before.xml" 'Favorite shortcut for KOReader')" || fail 'KOReader favorite control missing'
adb shell input tap $xy
sleep 1
[[ "$(favorite_state)" == true ]] || fail 'KOReader favorite did not become checked'

STEP=upgrade
ADB="$ADB" ./install.sh --serial "$SERIAL" --no-open-settings > "$RESULTS/upgrade.txt" 2>&1 || fail 'in-place update failed'
adb shell am start -n com.readeros.simple/.HomeActivity > "$RESULTS/start-home.txt" 2>&1
sleep 1
tap_element 'ReaderOS Settings'
sleep 1
[[ "$(favorite_state)" == true ]] || fail 'favorite did not survive in-place upgrade'

STEP=first-rollback
adb shell cmd package set-home-activity "$ORIGINAL_HOME" > "$RESULTS/restore-home.txt" 2>&1 || fail 'could not select original Home'
ADB="$ADB" ./rollback.sh --serial "$SERIAL" > "$RESULTS/rollback.txt" 2>&1 || fail 'data-retaining rollback failed'
if adb shell pm path com.readeros.simple | tr -d '\r' | grep -q '^package:'; then fail 'ReaderOS remains installed after rollback'; fi
home_query > "$RESULTS/home-after-rollback.txt"
grep -Fq "$ORIGINAL_PACKAGE/" "$RESULTS/home-after-rollback.txt" || fail 'original Home was not restored'
adb shell input keyevent KEYCODE_HOME
capture after-rollback

STEP=reinstall
ADB="$ADB" ./install.sh --serial "$SERIAL" --no-open-settings > "$RESULTS/reinstall.txt" 2>&1 || fail 'same-signer ReaderOS reinstall failed'
adb shell am start -n com.readeros.simple/.HomeActivity > "$RESULTS/reopen-home.txt" 2>&1
sleep 1
tap_element 'ReaderOS Settings'
sleep 1
[[ "$(favorite_state)" == true ]] || fail 'favorite did not survive uninstall -k and reinstall'

STEP=cleanup-guard
ADB="$ADB" ./cleanup.sh preview --serial "$SERIAL" > "$RESULTS/cleanup-preview.txt" 2>&1 || fail 'cleanup preview failed'
grep -q 'No verified cleanup profile' "$RESULTS/cleanup-preview.txt" || fail 'emulator was incorrectly treated as an approved cleanup target'
if ADB="$ADB" ./cleanup.sh apply --serial "$SERIAL" > "$RESULTS/cleanup-apply.txt" 2>&1; then fail 'cleanup apply unexpectedly accepted emulator'; fi
grep -q 'No verified cleanup profile' "$RESULTS/cleanup-apply.txt" || fail 'cleanup apply rejected emulator for an unexpected reason'

STEP=cleanup-fixture
fixture_dir="$RESULTS/fixtures"
mkdir -p "$fixture_dir"
key="$fixture_dir/test-only.jks"
"$JDK/bin/keytool" -genkeypair -noprompt -keystore "$key" -alias fixture -storepass fixturepass \
    -keypass fixturepass -dname 'CN=REL100 disposable fixture' -keyalg RSA -keysize 2048 -validity 1 >/dev/null 2>&1
FIXTURES_INSTALLED=1
for name in recorded preexisting; do
    pkg="com.readeros.rel100.$name"
    mkdir -p "$fixture_dir/$name"
    cat > "$fixture_dir/$name/AndroidManifest.xml" <<EOF
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="$pkg">
<uses-sdk android:minSdkVersion="30" android:targetSdkVersion="32"/>
<application android:label="REL100 $name fixture" android:hasCode="false"/>
</manifest>
EOF
    "$AAPT" package -f -M "$fixture_dir/$name/AndroidManifest.xml" -I "$PLATFORM" -F "$fixture_dir/$name-unsigned.apk" >/dev/null
    "$ZIPALIGN" -f 4 "$fixture_dir/$name-unsigned.apk" "$fixture_dir/$name-aligned.apk"
    "$APKSIGNER" sign --ks "$key" --ks-key-alias fixture --ks-pass pass:fixturepass \
        --key-pass pass:fixturepass --out "$fixture_dir/$name.apk" "$fixture_dir/$name-aligned.apk" >/dev/null 2>&1
    adb install -r "$fixture_dir/$name.apk" > "$RESULTS/fixture-$name-install.txt" 2>&1 || fail "test fixture install failed: $name"
done
adb shell pm list packages -d --user 0 | tr -d '\r' | sort > "$RESULTS/disabled-before-fixtures.txt"
adb shell pm disable-user --user 0 com.readeros.rel100.recorded > "$RESULTS/disable-recorded.txt" 2>&1 || fail 'could not disable recorded test fixture'
adb shell pm disable-user --user 0 com.readeros.rel100.preexisting > "$RESULTS/disable-preexisting.txt" 2>&1 || fail 'could not disable preexisting test fixture'
ledger="$READEROS_STATE_DIR/cleanup-$SERIAL/changed-packages.txt"
mkdir -p "$(dirname "$ledger")"
printf 'com.readeros.rel100.recorded\n' > "$ledger"
ADB="$ADB" ./cleanup.sh restore --serial "$SERIAL" > "$RESULTS/cleanup-restore.txt" 2>&1 || fail 'cleanup restore failed for recorded fixture'
[[ ! -s "$ledger" ]] || fail 'cleanup ledger was not emptied'
adb shell pm list packages -d --user 0 | tr -d '\r' | sort > "$RESULTS/disabled-after-restore.txt"
! grep -Fxq 'package:com.readeros.rel100.recorded' "$RESULTS/disabled-after-restore.txt" || fail 'recorded fixture remains disabled'
grep -Fxq 'package:com.readeros.rel100.preexisting' "$RESULTS/disabled-after-restore.txt" || fail 'unrecorded fixture was incorrectly enabled'
ADB="$ADB" ./cleanup.sh restore --serial "$SERIAL" > "$RESULTS/cleanup-repeat-restore.txt" 2>&1 || fail 'repeated cleanup restore failed'
adb shell pm enable --user 0 com.readeros.rel100.preexisting >/dev/null
for name in recorded preexisting; do adb uninstall "com.readeros.rel100.$name" > "$RESULTS/fixture-$name-uninstall.txt" 2>&1; done
FIXTURES_INSTALLED=0

STEP=final-rollback
adb shell cmd package set-home-activity "$ORIGINAL_HOME" >/dev/null || fail 'could not reselect original Home'
ADB="$ADB" ./rollback.sh --serial "$SERIAL" > "$RESULTS/final-rollback.txt" 2>&1 || fail 'final rollback failed'
ADB="$ADB" ./rollback.sh --serial "$SERIAL" > "$RESULTS/repeated-rollback.txt" 2>&1 || fail 'repeated rollback failed'
if adb shell pm path com.readeros.simple | tr -d '\r' | grep -q '^package:'; then fail 'ReaderOS remains after final rollback'; fi
home_query > "$RESULTS/home-final.txt"
grep -Fq "$ORIGINAL_PACKAGE/" "$RESULTS/home-final.txt" || fail 'original Home is not final default'
adb shell input keyevent KEYCODE_HOME
capture success
printf 'PASS: RC3 install/Home, favorite persistence after upgrade and -k rollback/reinstall, original Home, cleanup guard and selective fixture restore, repeated rollback\n' > "$RESULTS/RESULT.txt"
cat "$RESULTS/RESULT.txt"
