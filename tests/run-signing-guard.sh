#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
JDK="${JAVA_HOME:-$HOME/Applications/android-studio/jbr}"
original="$(sha256sum dist/ReaderOS-Simple-v1.0.apk | awk '{print $1}')"
fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT
if READEROS_KEYSTORE="$fixture/missing.jks" ./build.sh >"$fixture/missing.log" 2>&1; then
    echo 'Build accepted a missing signing key.' >&2; exit 1
fi
grep -q 'Refusing to rotate signing identity' "$fixture/missing.log"
"$JDK/bin/keytool" -genkeypair -noprompt -keystore "$fixture/wrong.jks" -alias readeros \
    -storepass readeros-local -keypass readeros-local -dname 'CN=Wrong Test Key' \
    -keyalg RSA -keysize 2048 -validity 1 >/dev/null 2>&1
printf 'readeros-local\n' > "$fixture/wrong-pass.txt"
chmod 600 "$fixture/wrong-pass.txt"
if READEROS_KEYSTORE="$fixture/wrong.jks" READEROS_SIGNING_PASS_FILE="$fixture/wrong-pass.txt" \
    ./build.sh >"$fixture/wrong.log" 2>&1; then
    echo 'Build accepted a different signing certificate.' >&2; exit 1
fi
grep -q 'existing v1.0 artifact preserved' "$fixture/wrong.log"
[[ "$(sha256sum dist/ReaderOS-Simple-v1.0.apk | awk '{print $1}')" == "$original" ]]
sha256sum -c dist/ReaderOS-Simple-v1.0.sha256 >/dev/null
echo 'Signing guard: PASS (missing/wrong key rejected; release APK unchanged)'
