#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# SmoothROM SDK compatibility helper. Safe to source from any module script.
# Sets:
#   SMOOTHROM_SDK   - numeric ro.build.version.sdk (0 if unknown)
#   SMOOTHROM_SDK36 - 1 when SDK >= 36 (Android 16+), else 0
# Service.sh detects once and exports both; direct launches re-detect locally.
# Android 15 (SDK 35) keeps its existing behavior on every guarded path.

smoothrom_detect_sdk() {
    if [ -z "${SMOOTHROM_SDK:-}" ]; then
        _sr_sdk=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)
        case "$_sr_sdk" in
            ''|*[!0-9]*) _sr_sdk=0 ;;
        esac
        SMOOTHROM_SDK=$_sr_sdk
        unset _sr_sdk
        export SMOOTHROM_SDK
    fi
    if [ "${SMOOTHROM_SDK:-0}" -ge 36 ] 2>/dev/null; then
        SMOOTHROM_SDK36=1
    else
        SMOOTHROM_SDK36=0
    fi
    export SMOOTHROM_SDK36
}

smoothrom_is_a16() {
    smoothrom_detect_sdk
    [ "$SMOOTHROM_SDK36" = "1" ]
}

smoothrom_sdk_tag() {
    smoothrom_detect_sdk
    if [ "$SMOOTHROM_SDK36" = "1" ]; then
        echo "Android16/SDK$SMOOTHROM_SDK"
    else
        echo "Android15/SDK$SMOOTHROM_SDK"
    fi
}
