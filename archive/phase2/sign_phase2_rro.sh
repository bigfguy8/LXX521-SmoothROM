#!/usr/bin/env bash
# sign_phase2_rro.sh — Reproducible signing & re-packaging for SmoothROM Phase 2 RRO
# Usage: ./sign_phase2_rro.sh --ks <keystore> --ks-alias <alias> [--ks-pass-file <file>] [--ks-key-pass-file <file>]

set -euo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PHASE2_DIR="$SCRIPT_DIR/phase2_rro"
MODULE_DIR="$SCRIPT_DIR/phase2_module"
APK_UNSIGNED="$PHASE2_DIR/phase2-rro-unsigned.apk"
APK_SIGNED="$PHASE2_DIR/phase2-rro.apk"
SHA256_FILE="$MODULE_DIR/phase2-rro.apk.sha256"
INSTALL_SH="$MODULE_DIR/install.sh"
MODULE_ZIP="$SCRIPT_DIR/phase2_rro_module.zip"
MODULE_ZIP_SHA256="$SCRIPT_DIR/phase2_rro_module.zip.sha256"

usage() {
    cat <<USAGE
Usage: $0 --ks <keystore> --ks-alias <alias> [--ks-pass-file <file>] [--ks-key-pass-file <file>]

Required:
  --ks <file>              Path to keystore (JKS/PKCS12)
  --ks-alias <name>        Key alias in keystore

Optional:
  --ks-pass-file <file>    Read keystore password from the first line of <file>
  --ks-key-pass-file <file> Read key password from the first line of <file>
                           (defaults to --ks-pass-file if omitted)

Environment:
  SMOOTHROM_KS_PASS        Keystore password (preferred for non-interactive CI)
  SMOOTHROM_KEY_PASS       Key password (defaults to SMOOTHROM_KS_PASS)
  APKSIGNER                Path to apksigner (default: apksigner in PATH)
  ZIPALIGN                 Path to zipalign (default: zipalign in PATH)

Plaintext --ks-pass / --ks-key-pass options are rejected: they leak through
shell history and `ps`. Passwords are written to 0600 temporary files and
passed to apksigner as `file:...`, so they never appear on its command line.

This script:
  1. Aligns the unsigned APK to 4-byte boundaries
  2. Signs with v1, v2, v3 schemes via apksigner
  3. Verifies signature with --min-sdk-version 35
  4. Updates phase2-rro.apk.sha256 and install.sh EXPECTED_SHA256
  5. Re-packs phase2_rro_module.zip and generates .sha256
USAGE
}

KS=""; KS_ALIAS=""; KS_PASS_FILE_ARG=""; KS_KEY_PASS_FILE_ARG=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --ks) KS="$2"; shift 2 ;;
        --ks-alias) KS_ALIAS="$2"; shift 2 ;;
        --ks-pass-file) KS_PASS_FILE_ARG="$2"; shift 2 ;;
        --ks-key-pass-file) KS_KEY_PASS_FILE_ARG="$2"; shift 2 ;;
        --ks-pass|--ks-key-pass)
            echo "ERROR: $1 is insecure (visible in ps/history)." >&2
            echo "Use --ks-pass-file/--ks-key-pass-file, SMOOTHROM_KS_PASS, or the prompt." >&2
            exit 1
            ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
    esac
done

if [[ -z "$KS" || -z "$KS_ALIAS" ]]; then
    echo "ERROR: --ks and --ks-alias are required" >&2
    usage
    exit 1
fi

if [[ ! -f "$KS" ]]; then
    echo "ERROR: Keystore not found: $KS" >&2
    exit 1
fi

if [[ ! -f "$APK_UNSIGNED" ]]; then
    echo "ERROR: Unsigned APK not found: $APK_UNSIGNED" >&2
    exit 1
fi

APKSIGNER="${APKSIGNER:-apksigner}"
ZIPALIGN="${ZIPALIGN:-zipalign}"

for cmd in "$APKSIGNER" "$ZIPALIGN"; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: $cmd not found in PATH" >&2
        exit 1
    fi
done

# Keep passwords out of argv/ps: wrap them in 0600 files and pass file: specs.
umask 077
KS_PASS_TMP=""
KS_KEY_PASS_TMP=""
cleanup_pass_files() {
    [[ -n "$KS_PASS_TMP" ]] && rm -f "$KS_PASS_TMP" 2>/dev/null || true
    [[ -n "$KS_KEY_PASS_TMP" ]] && rm -f "$KS_KEY_PASS_TMP" 2>/dev/null || true
}
trap cleanup_pass_files EXIT INT TERM

write_pass_file() {
    _wpf_label=$1
    _wpf_value=$2
    _wpf_file=$(mktemp "${TMPDIR:-/tmp}/smoothrom-${_wpf_label}.XXXXXX") || {
        echo "ERROR: cannot create temporary password file" >&2
        return 1
    }
    chmod 600 "$_wpf_file" 2>/dev/null || true
    if ! printf '%s\n' "$_wpf_value" > "$_wpf_file"; then
        rm -f "$_wpf_file"
        echo "ERROR: cannot write temporary password file" >&2
        return 1
    fi
    printf '%s\n' "$_wpf_file"
}

KS_PASS_VALUE="${SMOOTHROM_KS_PASS:-}"
if [[ -n "$KS_PASS_FILE_ARG" ]]; then
    if [[ ! -f "$KS_PASS_FILE_ARG" ]]; then
        echo "ERROR: keystore password file not found: $KS_PASS_FILE_ARG" >&2
        exit 1
    fi
    KS_PASS_SPEC="file:$KS_PASS_FILE_ARG"
else
    if [[ -z "$KS_PASS_VALUE" ]]; then
        read -rsp "Keystore password: " KS_PASS_VALUE; echo
    fi
    KS_PASS_TMP=$(write_pass_file ks "$KS_PASS_VALUE") || exit 1
    KS_PASS_SPEC="file:$KS_PASS_TMP"
fi

if [[ -n "$KS_KEY_PASS_FILE_ARG" ]]; then
    if [[ ! -f "$KS_KEY_PASS_FILE_ARG" ]]; then
        echo "ERROR: key password file not found: $KS_KEY_PASS_FILE_ARG" >&2
        exit 1
    fi
    KS_KEY_PASS_SPEC="file:$KS_KEY_PASS_FILE_ARG"
elif [[ -n "${SMOOTHROM_KEY_PASS:-}" ]]; then
    KS_KEY_PASS_TMP=$(write_pass_file key "$SMOOTHROM_KEY_PASS") || exit 1
    KS_KEY_PASS_SPEC="file:$KS_KEY_PASS_TMP"
elif [[ -n "$KS_PASS_FILE_ARG" ]]; then
    KS_KEY_PASS_SPEC="file:$KS_PASS_FILE_ARG"
else
    KS_KEY_PASS_TMP=$(write_pass_file key "$KS_PASS_VALUE") || exit 1
    KS_KEY_PASS_SPEC="file:$KS_KEY_PASS_TMP"
fi
unset KS_PASS_VALUE SMOOTHROM_KS_PASS SMOOTHROM_KEY_PASS

echo "=== 1. 4-byte alignment ==="
"$ZIPALIGN" -f -p 4 "$APK_UNSIGNED" "$APK_SIGNED"
echo "Aligned: $APK_SIGNED"

echo "=== 2. Signing (v1+v2+v3) ==="
"$APKSIGNER" sign \
    --ks "$KS" \
    --ks-key-alias "$KS_ALIAS" \
    --ks-pass "$KS_PASS_SPEC" \
    --key-pass "$KS_KEY_PASS_SPEC" \
    --v1-signing-enabled true \
    --v2-signing-enabled true \
    --v3-signing-enabled true \
    --min-sdk-version 35 \
    "$APK_SIGNED"

echo "=== 3. Verification ==="
"$APKSIGNER" verify --verbose --min-sdk-version 35 "$APK_SIGNED"

echo "=== 4. SHA-256 update ==="
NEW_SHA256=$(sha256sum "$APK_SIGNED" | cut -d' ' -f1)
echo "New SHA-256: $NEW_SHA256"

echo "$NEW_SHA256  $(basename "$APK_SIGNED")" > "$SHA256_FILE"
echo "Updated $SHA256_FILE"

# Update EXPECTED_SHA256 in install.sh
sed -i "s/^EXPECTED_SHA256=.*/EXPECTED_SHA256=\"$NEW_SHA256\"/" "$INSTALL_SH"
echo "Updated $INSTALL_SH"

echo "=== 5. Re-pack module ZIP ==="
cd "$SCRIPT_DIR"
rm -f "$MODULE_ZIP"
zip -r -X "$MODULE_ZIP" phase2_module -x "*/.git/*"
zip -T "$MODULE_ZIP"
sha256sum "$MODULE_ZIP" > "$MODULE_ZIP_SHA256"
echo "Module ZIP: $MODULE_ZIP"
cat "$MODULE_ZIP_SHA256"

echo "=== DONE ==="
echo "Signed APK:   $APK_SIGNED"
echo "SHA-256 file: $SHA256_FILE"
echo "Module ZIP:   $MODULE_ZIP"
