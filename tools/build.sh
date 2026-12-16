#!/usr/bin/env bash
# SmoothROM v3.0.0 build entry point.
# The Makefile is the single source of truth; this wrapper keeps older
# automation working without building the retired split/full_features ZIPs.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
exec make build "$@"
