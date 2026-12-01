#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT
export RELEASE_OUTPUT_DIR="$fixture/release"
./package-kit.sh >/dev/null
sha256sum -c "$RELEASE_OUTPUT_DIR/ReaderOS-Simple-v1.0-kit.sha256" >/dev/null
sha256sum -c "$RELEASE_OUTPUT_DIR/SHA256SUMS-v1.0" >/dev/null
tar -xzf "$RELEASE_OUTPUT_DIR/ReaderOS-Simple-v1.0-kit.tar.gz" -C "$fixture"
kit="$fixture/readeros-simple-v1.0"
[[ -f "$kit/docs/engineering/V1_ENGINEERING_REPORT.md" && -f "$kit/docs/QUICK_START.md" && ! -e "$kit/build/readeros-signing.jks" ]]
if tar -tzf "$RELEASE_OUTPUT_DIR/ReaderOS-Simple-v1.0-kit.tar.gz" | grep -E 'ReaderOS-Simple-v0\.|\.jks|archive/|/src/|/tests/'; then
    echo 'Kit unexpectedly contains development or old release artifact' >&2; exit 1
fi
export MOCK_STATE="$fixture/device" ADB="$PWD/tests/mock-adb.sh"
export READEROS_STATE_DIR="$fixture/records"
mkdir -p "$MOCK_STATE"
touch "$MOCK_STATE/koreader"
(cd "$kit" && sha256sum -c dist/ReaderOS-Simple-v1.0.sha256 >/dev/null && ./install.sh --no-open-settings > "$fixture/install.log")
[[ -f "$MOCK_STATE/readeros" ]]
(cd "$kit" && ./rollback.sh > "$fixture/rollback.log")
[[ ! -f "$MOCK_STATE/readeros" && -f "$MOCK_STATE/koreader" ]]
printf 'tamper' >> "$kit/dist/ReaderOS-Simple-v1.0.apk"
if (cd "$kit" && ./install.sh --no-open-settings > "$fixture/tamper.log" 2>&1); then
    echo 'Tampered APK passed installer checksum check' >&2; exit 1
fi
grep -q 'checksum mismatch' "$fixture/tamper.log"
[[ ! -f "$MOCK_STATE/readeros" ]]
JDK="${JAVA_HOME:-$HOME/Applications/android-studio/jbr}"
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
export PATH="$JDK/bin:$PATH"
"$JDK/bin/keytool" -genkeypair -noprompt -keystore "$fixture/wrong.jks" -alias readeros \
    -storepass testwrong -keypass testwrong -dname 'CN=Wrong Kit Test' \
    -keyalg RSA -keysize 2048 -validity 1 >/dev/null 2>&1
"$SDK/build-tools/36.0.0/apksigner" sign --ks "$fixture/wrong.jks" \
    --ks-key-alias readeros --ks-pass pass:testwrong --key-pass pass:testwrong \
    --out "$kit/dist/ReaderOS-Simple-v1.0.apk" build/aligned.apk >/dev/null 2>&1
(cd "$kit" && sha256sum dist/ReaderOS-Simple-v1.0.apk > dist/ReaderOS-Simple-v1.0.sha256)
if (cd "$kit" && ./install.sh --no-open-settings > "$fixture/wrong-signer.log" 2>&1); then
    echo 'Re-signed APK passed installer certificate check' >&2; exit 1
fi
grep -q 'unfamiliar signing certificate' "$fixture/wrong-signer.log"
[[ ! -f "$MOCK_STATE/readeros" ]]
echo 'Kit checks: PASS (extract, checksum, install, rollback, tamper and signer rejection)'
