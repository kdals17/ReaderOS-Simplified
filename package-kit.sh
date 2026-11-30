#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
APP=dist/ReaderOS-Simple-v1.0.apk
CHECKSUM=dist/ReaderOS-Simple-v1.0.sha256
[[ -f "$APP" && -f "$CHECKSUM" ]] || { echo 'Build the APK first with ./build.sh.' >&2; exit 1; }
sha256sum -c "$CHECKSUM" >/dev/null
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
JDK="${JAVA_HOME:-$HOME/Applications/android-studio/jbr}"
[[ -d "$JDK/bin" ]] && export PATH="$JDK/bin:$PATH"
APKSIGNER="${APKSIGNER:-$SDK/build-tools/36.0.0/apksigner}"
"$APKSIGNER" verify "$APP" >/dev/null 2>&1 || { echo 'APK signature invalid.' >&2; exit 1; }
certificate="$("$APKSIGNER" verify --print-certs "$APP" 2>/dev/null | sed -n 's/^Signer #1 certificate SHA-256 digest: //p')"
[[ "$certificate" == 3b44b8ad1bb6019b45c5fc379fa62672475c1cf6e41a15edc46dab988a0a8632 ]] || {
    echo 'APK signer differs from installed ReaderOS; kit not created.' >&2; exit 1;
}
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
root="$stage/readeros-simple-v1.0"
mkdir -p "$root/dist"
cp "$APP" "$CHECKSUM" "$root/dist/"
cp install.sh rollback.sh cleanup.sh cleanup-allowlist-100135924.txt README.md QUICK_START.md COMPATIBILITY.md SECURITY_PRIVACY.md RELEASE_NOTES.md V1_ENGINEERING_REPORT.md "$root/"
chmod +x "$root"/{install,rollback,cleanup}.sh
tar -czf dist/ReaderOS-Simple-v1.0-kit.tar.gz -C "$stage" readeros-simple-v1.0
printf 'Created %s\n' dist/ReaderOS-Simple-v1.0-kit.tar.gz
sha256sum dist/ReaderOS-Simple-v1.0-kit.tar.gz | tee dist/ReaderOS-Simple-v1.0-kit.sha256
sha256sum "$APP" dist/ReaderOS-Simple-v1.0-kit.tar.gz > dist/SHA256SUMS-v1.0
