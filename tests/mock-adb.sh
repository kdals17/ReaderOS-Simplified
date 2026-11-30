#!/usr/bin/env bash
# Host-only ADB fixture. MOCK_STATE is a temporary test directory.
set -euo pipefail
[[ -n "${MOCK_STATE:-}" ]] || exit 90
if [[ "${1:-}" == devices ]]; then
    printf 'List of devices attached\nMOCK123\tdevice product:mock model:100135924\n'
    [[ "${MOCK_MULTIPLE_DEVICES:-0}" != 1 ]] || printf 'MOCK456\tdevice product:mock model:second\n'
    exit 0
fi
[[ "${1:-}" == -s && "${2:-}" == MOCK123 ]] || exit 91
shift 2
case "${1:-}" in
get-state) echo device;;
install)
    [[ "${MOCK_FAIL_INSTALL:-0}" != 1 ]] || { echo 'Failure [INSTALL_FAILED_INSUFFICIENT_STORAGE]' >&2; exit 1; }
    case "$*" in
        *ReaderOS-Simple-v1.0.apk*) touch "$MOCK_STATE/readeros"; printf '8\n' > "$MOCK_STATE/readeros-version";;
        *ReaderOS-Simple-v0.3.apk*) touch "$MOCK_STATE/readeros"; printf '4\n' > "$MOCK_STATE/readeros-version";;
        *koreader-android-x86_64*) touch "$MOCK_STATE/koreader";;
        *) exit 92;;
    esac
    echo Success;;
uninstall)
    [[ "${2:-}" == -k && "${3:-}" == --user && "${4:-}" == 0 && "${5:-}" == com.readeros.simple ]] || exit 93
    [[ "${MOCK_FAIL_UNINSTALL:-0}" != 1 ]] || { echo 'Failure [DELETE_FAILED_INTERNAL_ERROR]' >&2; exit 1; }
    rm -f "$MOCK_STATE/readeros" "$MOCK_STATE/readeros-version"; echo Success;;
shell)
    shift
    case "${1:-} ${2:-}" in
        'cmd package')
            [[ "${3:-}" == uninstall && "${4:-}" == -k && "${5:-}" == --user &&
               "${6:-}" == 0 && "${7:-}" == com.readeros.simple ]] || exit 93
            [[ "${MOCK_FAIL_UNINSTALL:-0}" != 1 ]] || { echo 'Failure [DELETE_FAILED_INTERNAL_ERROR]' >&2; exit 1; }
            rm -f "$MOCK_STATE/readeros" "$MOCK_STATE/readeros-version"
            echo 'Success';;
        'getprop ro.build.version.sdk') echo "${MOCK_API:-34}";;
        'getprop ro.build.version.release') echo "${MOCK_RELEASE:-14}";;
        'getprop ro.product.cpu.abilist') echo "${MOCK_ABIS:-x86_64,x86}";;
        'getprop ro.product.cpu.abi') echo x86_64;;
        'getprop ro.product.model') echo "${MOCK_MODEL:-100135924}";;
        'getprop ro.product.device') echo "${MOCK_DEVICE:-mid7021_mq}";;
        'am get-current-user') echo "${MOCK_USER:-0}";;
        'am start') echo 'Starting: Intent';;
        'pm path')
            case "${3:-}" in
                org.koreader.launcher) [[ -f "$MOCK_STATE/koreader" ]] && echo package:/data/app/koreader.apk || true;;
                com.readeros.simple) [[ -f "$MOCK_STATE/readeros" ]] && echo package:/data/app/readeros.apk || true;;
                *) exit 94;;
            esac;;
        'pm list')
            mode="${4:-}"
            for pkg in com.android.settings com.android.systemui com.android.launcher3 com.google.android.youtube com.google.android.apps.youtube.music com.google.android.apps.books; do
                [[ "${MOCK_NO_READERS:-0}" == 1 && "$pkg" == com.google.android.apps.books ]] && continue
                if [[ "$mode" == -d ]]; then
                    grep -Fxq "$pkg" "$MOCK_STATE/disabled" 2>/dev/null && echo "package:$pkg" || true
                elif [[ "$mode" == -s || "$mode" == --user ]]; then
                    echo "package:$pkg"
                fi
            done
            if [[ "$mode" == --user ]]; then
                [[ -f "$MOCK_STATE/koreader" ]] && echo package:org.koreader.launcher || true
                [[ -f "$MOCK_STATE/readeros" ]] && echo package:com.readeros.simple || true
                [[ -f "$MOCK_STATE/kindle" ]] && echo package:com.amazon.kindle || true
                [[ -f "$MOCK_STATE/libby" ]] && echo package:com.overdrive.mobile.android.libby || true
                [[ -f "$MOCK_STATE/moon" ]] && echo package:com.flyersoft.moonreader || true
            fi;;
        'pm disable-user')
            pkg="${5:-}"; [[ -n "$pkg" ]] || exit 95
            grep -Fxq "$pkg" "$MOCK_STATE/disabled" 2>/dev/null || echo "$pkg" >> "$MOCK_STATE/disabled"
            echo "Package $pkg new state: disabled-user";;
        'pm enable')
            pkg="${5:-}"; [[ -n "$pkg" ]] || exit 96
            [[ "${MOCK_FAIL_ENABLE:-0}" != 1 ]] || exit 1
            if [[ -f "$MOCK_STATE/disabled" ]]; then
                grep -Fxv "$pkg" "$MOCK_STATE/disabled" > "$MOCK_STATE/disabled.tmp" || true
                mv "$MOCK_STATE/disabled.tmp" "$MOCK_STATE/disabled"
            fi
            echo "Package $pkg new state: enabled";;
        'dumpsys package')
            [[ "${3:-}" == com.readeros.simple && -f "$MOCK_STATE/readeros" ]] || exit 99
            echo 'Package [com.readeros.simple]:'
            echo "  versionCode=$(cat "$MOCK_STATE/readeros-version" 2>/dev/null || echo 8) minSdk=30 targetSdk=32";;
        *) echo "Unexpected mock shell command: $*" >&2; exit 97;;
    esac;;
*) echo "Unexpected mock command: $*" >&2; exit 98;;
esac
