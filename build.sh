#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
JDK="${JAVA_HOME:-$HOME/Applications/android-studio/jbr}"
export PATH="$JDK/bin:$PATH"
TOOLS="$SDK/build-tools/36.0.0"
PLATFORM="$SDK/platforms/android-37.0/android.jar"
for file in "$JDK/bin/javac" "$JDK/bin/keytool" "$TOOLS/aapt" "$TOOLS/d8" "$TOOLS/zipalign" "$TOOLS/apksigner" "$PLATFORM"; do
    [[ -e "$file" ]] || { echo "Missing build prerequisite: $file" >&2; exit 1; }
done
mkdir -p build/classes dist
OUTPUT=dist/ReaderOS-Simple-v1.0.apk
KEYSTORE="${READEROS_KEYSTORE:-build/rc1-signing.jks}"
PASS_FILE="${READEROS_SIGNING_PASS_FILE:-build/rc1-signing-pass.txt}"
if [[ ! -f "$KEYSTORE" ]]; then
    echo "Missing original ReaderOS signing key: $KEYSTORE. Refusing to rotate signing identity." >&2
    exit 1
fi
[[ -f "$PASS_FILE" ]] || { echo "Missing private signing password file: $PASS_FILE" >&2; exit 1; }
if [[ -z "${READEROS_KEYSTORE:-}" ]]; then chmod 600 "$KEYSTORE" "$PASS_FILE"; fi
"$JDK/bin/javac" -source 8 -target 8 -Xlint:-options -cp "$PLATFORM" -d build/classes src/com/readeros/simple/*.java
"$TOOLS/d8" --min-api 30 --output build build/classes/com/readeros/simple/*.class
"$TOOLS/aapt" package -f -M AndroidManifest.xml -S res -I "$PLATFORM" -F build/unsigned.apk
(cd build && "$TOOLS/aapt" add unsigned.apk classes.dex >/dev/null)
"$TOOLS/zipalign" -f 4 build/unsigned.apk build/aligned.apk
candidate=build/stable-candidate.apk
rm -f "$candidate" "$candidate.idsig"
trap 'rm -f build/stable-candidate.apk build/stable-candidate.apk.idsig' EXIT
"$TOOLS/apksigner" sign --ks "$KEYSTORE" --ks-key-alias readeros \
    --ks-pass "file:$PASS_FILE" \
    --out "$candidate" build/aligned.apk
"$TOOLS/apksigner" verify --verbose "$candidate"
actual_cert="$("$TOOLS/apksigner" verify --print-certs "$candidate" 2>/dev/null | sed -n 's/^Signer #1 certificate SHA-256 digest: //p')"
expected_cert=3b44b8ad1bb6019b45c5fc379fa62672475c1cf6e41a15edc46dab988a0a8632
if [[ "$actual_cert" != "$expected_cert" ]]; then
    echo "Signing certificate differs from installed v0.3; existing v1.0 artifact preserved." >&2
    exit 1
fi
mv "$candidate" "$OUTPUT"
rm -f "$OUTPUT.idsig"
sha256sum "$OUTPUT" | tee dist/ReaderOS-Simple-v1.0.sha256
