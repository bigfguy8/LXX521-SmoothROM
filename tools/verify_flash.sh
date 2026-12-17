#!/usr/bin/env bash
# shellcheck shell=bash
# Pre-install verification script for SmoothROM LXX521
# Verifies ZIP integrity and checksum before installing the KernelSU module.
# Usage: ./tools/verify_flash.sh [ZIP_FILE] [SHA256SUMS_FILE]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$SCRIPT_DIR"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() { echo -e "${BLUE}[INFO]${NC} $*"; }
log_ok() { echo -e "${GREEN}[OK]${NC} $*"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_err() { echo -e "${RED}[ERR]${NC} $*"; }

# Default files
DEFAULT_SUMS="SHA256SUMS.txt"

show_usage() {
    cat <<EOF
Usage: tools/verify_flash.sh [ZIP_FILE] [SHA256SUMS_FILE]

Verifies a SmoothROM ZIP file against known checksums before installation.

Arguments:
  ZIP_FILE        Path to the ZIP file to verify (optional, will prompt if omitted)
  SHA256SUMS_FILE Path to checksum file (default: SHA256SUMS.txt in repo root)

Examples:
  $0 LXX521_SmoothROM_v<version>_ALL_IN_ONE_KSU.zip
  $0 /path/to/module.zip SHA256SUMS.txt
  $0  # Interactive mode

Exit codes:
  0 - Verification passed
  1 - Verification failed
  2 - File not found
  3 - Checksum mismatch
EOF
}

# Parse arguments
ZIP_FILE="${1:-}"
SUMS_FILE="${2:-$DEFAULT_SUMS}"

if [ "$ZIP_FILE" = "-h" ] || [ "$ZIP_FILE" = "--help" ]; then
    show_usage
    exit 0
fi

# If no ZIP provided, list available and prompt
if [ -z "$ZIP_FILE" ]; then
    log_info "No ZIP file specified. Available release ZIPs (from GitHub Releases):"
    if [ -f "$SUMS_FILE" ]; then
        awk '{print "  " $2}' "$SUMS_FILE"
    else
        log_warn "No $SUMS_FILE found in current directory"
    fi
    echo
    read -rp "Enter ZIP filename to verify: " ZIP_FILE
    [ -z "$ZIP_FILE" ] && { log_err "No file specified"; exit 2; }
fi

# Verify files exist
if [ ! -f "$ZIP_FILE" ]; then
    log_err "ZIP file not found: $ZIP_FILE"
    exit 2
fi

if [ ! -f "$SUMS_FILE" ]; then
    log_err "Checksum file not found: $SUMS_FILE"
    log_info "Download SHA256SUMS.txt from the GitHub release page"
    exit 2
fi

# Extract expected hash for this file
ZIP_BASENAME=$(basename "$ZIP_FILE")
EXPECTED_HASH=$(grep " $ZIP_BASENAME$" "$SUMS_FILE" | awk '{print $1}')

if [ -z "$EXPECTED_HASH" ]; then
    log_warn "No checksum entry found for '$ZIP_BASENAME' in $SUMS_FILE"
    log_info "Available entries:"
    awk '{print "  " $2 " -> " $1}' "$SUMS_FILE"
    read -rp "Continue anyway? [y/N] " -n 1 REPLY
    echo
    [[ ! $REPLY =~ ^[Yy]$ ]] && exit 2
else
    log_info "Found expected hash for $ZIP_BASENAME"
fi

# Compute actual hash
log_info "Computing SHA-256 of $ZIP_FILE..."
ACTUAL_HASH=$(sha256sum "$ZIP_FILE" | awk '{print $1}')

echo
echo "========================================="
echo "  SHA-256 Verification"
echo "========================================="
echo "File:      $ZIP_BASENAME"
echo "Expected:  $EXPECTED_HASH"
echo "Actual:    $ACTUAL_HASH"
echo "========================================="

if [ -n "$EXPECTED_HASH" ] && [ "$ACTUAL_HASH" = "$EXPECTED_HASH" ]; then
    log_ok "CHECKSUM MATCH — File is intact and authentic"
    echo
    log_info "Safe to install via KernelSU Manager -> Modules -> Install from storage:"
    echo "  $ZIP_FILE"
    exit 0
else
    log_err "CHECKSUM MISMATCH — File is corrupted or tampered"
    echo
    log_err "DO NOT INSTALL THIS FILE"
    exit 3
fi