#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
JDK="${JAVA_HOME:-$HOME/Applications/android-studio/jbr}"
export PATH="$JDK/bin:$PATH"
TOOLS="$SDK/build-tools/36.0.0"
APP=dist/ReaderOS-Simple-v1.0.apk
BASE=dist/ReaderOS-Simple-v0.3.apk
RC1=dist/ReaderOS-Simple-v1.0-RC1.apk
RC2=dist/ReaderOS-Simple-v1.0-RC2.apk
[[ -f "$APP" && -f "$BASE" && -f "$RC1" && -f "$RC2" ]] || { echo 'Expected v1.0, RC2, RC1, and stable v0.3 APKs.' >&2; exit 1; }
"$TOOLS/apksigner" verify "$APP" >/dev/null 2>&1
"$TOOLS/zipalign" -c 4 "$APP"
badging="$("$TOOLS/aapt" dump badging "$APP")"
manifest="$("$TOOLS/aapt" dump xmltree "$APP" AndroidManifest.xml)"
grep -q "package: name='com.readeros.simple' versionCode='8' versionName='1.0'" <<< "$badging"
grep -q "sdkVersion:'30'" <<< "$badging"
grep -q "application-label:'ReaderOS'" <<< "$badging"
grep -q "application-icon-160:'res/drawable/ic_readeros.xml'" <<< "$badging"
grep -q 'android.intent.category.HOME' <<< "$manifest"
grep -q 'android.intent.category.DEFAULT' <<< "$manifest"
grep -q 'android:taskAffinity.*=""' <<< "$manifest"
grep -q 'android:launchMode.*0x2' <<< "$manifest"
grep -q 'android:exported.*0xffffffff' <<< "$manifest"
for package in org.koreader.launcher com.amazon.kindle com.overdrive.mobile.android.libby com.google.android.apps.books com.flyersoft.moonreader com.flyersoft.moonreaderp; do
    grep -q "$package" <<< "$manifest" || { echo "Missing package query: $package" >&2; exit 1; }
done
grep -q 'ReaderSettingsActivity' <<< "$manifest"
if grep -q 'usesCleartextTraffic' <<< "$manifest"; then
    echo 'Unexpected app-wide cleartext traffic permission' >&2; exit 1
fi
cert() { "$TOOLS/apksigner" verify --print-certs "$1" 2>/dev/null | sed -n 's/^Signer #1 certificate SHA-256 digest: //p'; }
[[ "$(cert "$APP")" == "$(cert "$BASE")" ]]
[[ "$(cert "$APP")" == "$(cert "$RC1")" ]]
[[ "$(cert "$APP")" == "$(cert "$RC2")" ]]
sha256sum -c dist/ReaderOS-Simple-v1.0.sha256 >/dev/null
echo 'Package checks: PASS (version, HOME, reader visibility, settings, icon, signing continuity, SHA-256)'
