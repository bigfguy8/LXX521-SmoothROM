# SmoothROM LXX521 Makefile
#
# Usage:
#   make build                 build ALL_IN_ONE KernelSU ZIP + checksum
#   make test                  static validation of modules, scripts and overlay packs
#   make test-adapters         Linux adapter suites (KernelSU + Magisk + cross-manager)
#   make check                 verify built ZIP (integrity, layout, versions)
#   make sums                  write SHA256SUMS.txt for release artifact
#   make verify-release        require the ZIP to match EXPECTED_SHA256
#   make reproducibility-check build twice and compare SHA-256
#   make release               reproducible build + tests + sums + checks
#   make clean                 remove build output for the current VERSION
#
# Single artifact: LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip

SHELL := $(shell command -v bash 2>/dev/null || echo /bin/sh)
ROOT_DIR := $(CURDIR)
VERSION ?= $(shell cat VERSION 2>/dev/null || echo "unknown")
VERSION_CODE := $(shell printf '%s' '$(VERSION)' | awk -F. '{printf "%d", ($$1 * 1000) + ($$2 * 100) + ($$3 * 10)}')
DATE := $(shell date +%Y%m%d)
MODULE_ID := smoothrom300-allinone
MODULE_NAME := SmoothROM v$(VERSION) ALL-IN-ONE (Liquid Glass Pro)
SUPPORT_URL := https://github.com/bigfguy8/LXX521-SmoothROM/releases/tag/v$(VERSION)

OUT_DIR := $(ROOT_DIR)/out
LIB := $(ROOT_DIR)/lib/srom_lib.sh
PYTHON ?= python3
EXPECTED_SHA256 := $(ROOT_DIR)/EXPECTED_SHA256

# Single module: ALL_IN_ONE
MODULE_DIR := all-in-one-v300
ZIP_NAME := LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip

.PHONY: all build test test-adapters check sums release clean lint version help \
        verify-release reproducibility-check

all: build

version:
	@echo "Version: $(VERSION)"
	@echo "Version Code: $(VERSION_CODE)"

# --------------------------------------------------------------------------
# Build: Single ALL_IN_ONE ZIP
# --------------------------------------------------------------------------
build:
	@set -e; \
	case '$(VERSION)' in [0-9]*.[0-9]*.[0-9]*) ;; *) echo "ERROR: invalid VERSION '$(VERSION)'" >&2; exit 1;; esac; \
	case '$(VERSION)' in *[!0-9.]*|.*|*.|*..*|*.*.*.*) echo "ERROR: invalid VERSION '$(VERSION)'" >&2; exit 1;; esac; \
	zipname="LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip"; \
	echo "==> building $$zipname"; \
	command -v "$(PYTHON)" >/dev/null 2>&1 || { echo "ERROR: $(PYTHON) is required for deterministic builds" >&2; exit 1; }; \
	test -f "modules/$(MODULE_DIR)/system/media/bootanimation.zip" || { echo "ERROR: missing modules/$(MODULE_DIR)/system/media/bootanimation.zip" >&2; exit 1; }; \
	rm -rf "$(OUT_DIR)/$(MODULE_DIR)"; \
	mkdir -p "$(OUT_DIR)/$(MODULE_DIR)"; \
	cp -a "modules/$(MODULE_DIR)/." "$(OUT_DIR)/$(MODULE_DIR)/"; \
	rm -rf "$(OUT_DIR)/$(MODULE_DIR)/out" "$(OUT_DIR)/$(MODULE_DIR)"/*.zip "$(OUT_DIR)/$(MODULE_DIR)"/*.sha256; \
	mkdir -p "$(OUT_DIR)/$(MODULE_DIR)/system/bin"; \
	cp "$(LIB)" "$(OUT_DIR)/$(MODULE_DIR)/system/bin/srom_lib.sh"; \
	chmod 0755 "$(OUT_DIR)/$(MODULE_DIR)/system/bin/srom_lib.sh"; \
	chmod 0755 "$(OUT_DIR)/$(MODULE_DIR)/service.sh" "$(OUT_DIR)/$(MODULE_DIR)/customize.sh" \
	           "$(OUT_DIR)/$(MODULE_DIR)/uninstall.sh" 2>/dev/null || true; \
	sed -i \
	  -e "s|^id=.*|id=$(MODULE_ID)|" \
	  -e "s|^name=.*|name=$(MODULE_NAME)|" \
	  -e "s|^version=.*|version=v$(VERSION)|" \
	  -e "s|^versionCode=.*|versionCode=$(VERSION_CODE)|" \
	  -e "s|^support=.*|support=$(SUPPORT_URL)|" \
	  -e "s|^release=.*|release=$(SUPPORT_URL)|" \
	  -e "s|v2\.7\.0|v$(VERSION)|g" \
	  -e "s|v3\.0\.0|v$(VERSION)|g" \
	  "$(OUT_DIR)/$(MODULE_DIR)/module.prop"; \
	mkdir -p "$(OUT_DIR)/$(MODULE_DIR)/system/media" "$(OUT_DIR)/$(MODULE_DIR)/assets/sounds"; \
	cp -a "modules/$(MODULE_DIR)/system/media/wallpapers" "$(OUT_DIR)/$(MODULE_DIR)/system/media/"; \
	cp -a "modules/$(MODULE_DIR)/system/media/bootanimation.zip" "$(OUT_DIR)/$(MODULE_DIR)/system/media/"; \
	cp -a "modules/$(MODULE_DIR)/assets/sounds/." "$(OUT_DIR)/$(MODULE_DIR)/assets/sounds/"; \
	cp -a "modules/$(MODULE_DIR)/assets/gestures.conf.sample" "$(OUT_DIR)/$(MODULE_DIR)/assets/"; \
	cp -a "modules/$(MODULE_DIR)/install-fonts.sh" "$(OUT_DIR)/$(MODULE_DIR)/"; \
	cp -a "modules/$(MODULE_DIR)/assets/fonts" "$(OUT_DIR)/$(MODULE_DIR)/assets/"; \
	cp -a "modules/$(MODULE_DIR)/assets/icons" "$(OUT_DIR)/$(MODULE_DIR)/assets/"; \
	chmod 0755 "$(OUT_DIR)/$(MODULE_DIR)/install-fonts.sh"; \
	find "$(OUT_DIR)/$(MODULE_DIR)" -type d -exec chmod 0755 {} \;; \
	find "$(OUT_DIR)/$(MODULE_DIR)" -type f -exec chmod 0644 {} \;; \
	chmod 0755 "$(OUT_DIR)/$(MODULE_DIR)/service.sh" "$(OUT_DIR)/$(MODULE_DIR)/customize.sh" \
	           "$(OUT_DIR)/$(MODULE_DIR)/uninstall.sh" "$(OUT_DIR)/$(MODULE_DIR)/install-fonts.sh" \
	           "$(OUT_DIR)/$(MODULE_DIR)/system/bin/srom_lib.sh"; \
	"$(PYTHON)" tools/build_zip.py "$$zipname" "$(OUT_DIR)/$(MODULE_DIR)"; \
	unzip -t "$$zipname" >/dev/null; \
	sha256sum "$$zipname" > "$$zipname.sha256"; \
	chmod 0644 "$$zipname" "$$zipname.sha256"; \
	printf '    %s  (%s)\n' "$$zipname" "$$(du -h "$$zipname" | cut -f1)"; \
	echo "Build complete: 1 ZIP."

# --------------------------------------------------------------------------
# Validation
# --------------------------------------------------------------------------
test:
	@sh tests/run.sh

# Linux-only adapter suites: on Windows/MSYS, [ -x ] does not reliably
# report chmod +x fixture files, so these run in Linux CI instead.
test-adapters:
	@rc=0; \
	sh tests/ksu_adapter.sh || rc=1; \
	sh tests/magisk_adapter.sh || rc=1; \
	sh tests/cross_manager.sh || rc=1; \
	exit $$rc

lint:
	@set -e; \
	if command -v shellcheck >/dev/null 2>&1; then \
	  shellcheck -S warning -x -s sh lib/srom_lib.sh modules/all-in-one-v300/*.sh \
	    modules/smoothrom240-*/*.sh tests/*.sh; \
	  shellcheck -S warning -x -s bash tools/build.sh tools/verify_flash.sh; \
	  shellcheck -S warning -x -s sh tools/check_smoothrom.sh tools/test_after_reboot.sh; \
	  echo "shellcheck passed"; \
	else echo "shellcheck not installed - skipped"; fi; \
	"$(PYTHON)" -c 'compile(open("tools/build_zip.py", encoding="utf-8").read(), "tools/build_zip.py", "exec")'; \
	echo "python build script compiles"

check:
	@sh tests/check_zips.sh

sums:
	@test -f "LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip" || { \
	  echo "ERROR: missing LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip - run 'make build'" >&2; exit 1; \
	}
	@rm -f SHA256SUMS.txt
	@sha256sum "LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip" > SHA256SUMS.txt
	@echo "Wrote SHA256SUMS.txt:"; cat SHA256SUMS.txt

verify-release:
	@set -e; \
	zipname="LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip"; \
	test -f "$$zipname" || { echo "ERROR: missing $$zipname - run 'make build'" >&2; exit 1; }; \
	test -f "$(EXPECTED_SHA256)" || { echo "ERROR: missing EXPECTED_SHA256" >&2; exit 1; }; \
	expected=$$(tr -d '[:space:]' < "$(EXPECTED_SHA256)"); \
	case "$$expected" in ''|*[!0-9a-fA-F]*) echo "ERROR: EXPECTED_SHA256 is not hex" >&2; exit 1;; esac; \
	[ "$${#expected}" -eq 64 ] || { echo "ERROR: EXPECTED_SHA256 is not 64 hex characters" >&2; exit 1; }; \
	actual=$$(sha256sum "$$zipname" | cut -d' ' -f1); \
	if [ "$$actual" != "$$expected" ]; then \
	  echo "ERROR: artifact SHA-256 does not match EXPECTED_SHA256" >&2; \
	  echo "  actual:   $$actual" >&2; \
	  echo "  expected: $$expected" >&2; \
	  exit 1; \
	fi; \
	sha256sum -c "$$zipname.sha256" >/dev/null; \
	if [ -f SHA256SUMS.txt ]; then sha256sum -c SHA256SUMS.txt >/dev/null; fi; \
	echo "Artifact matches EXPECTED_SHA256: $$actual"

reproducibility-check:
	@set -e; \
	zipname="LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip"; \
	echo "==> reproducibility build 1"; \
	$(MAKE) build >/dev/null; \
	first=$$(sha256sum "$$zipname" | cut -d' ' -f1); \
	echo "==> reproducibility build 2 (clean)"; \
	$(MAKE) clean >/dev/null; \
	$(MAKE) build >/dev/null; \
	second=$$(sha256sum "$$zipname" | cut -d' ' -f1); \
	if [ "$$first" != "$$second" ]; then \
	  echo "ERROR: clean builds are not reproducible" >&2; \
	  echo "  build 1: $$first" >&2; \
	  echo "  build 2: $$second" >&2; \
	  exit 1; \
	fi; \
	echo "Two clean builds produced the same SHA-256: $$second"

release: reproducibility-check test sums check verify-release
	@echo ""
	@echo "Release artifact ready (v$(VERSION)):"
	@ls -1 LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip

clean:
	@rm -rf "$(OUT_DIR)"
	@rm -f LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip.sha256
	@rm -f SHA256SUMS.txt
	@echo "Cleaned v$(VERSION) build output."

help:
	@echo "SmoothROM LXX521 Makefile - v$(VERSION)"
	@echo ""
	@echo "  make build    Build v$(VERSION) ALL_IN_ONE KernelSU ZIP"
	@echo "  make test     Static validation (syntax, module.prop, packs, safety)"
	@echo "  make test-adapters  Linux-only KernelSU, Magisk and cross-manager adapter tests"
	@echo "  make check    Verify built ZIP integrity and layout"
	@echo "  make sums     Generate SHA256SUMS.txt"
	@echo "  make verify-release  Require the ZIP to match EXPECTED_SHA256"
	@echo "  make reproducibility-check  Build twice and compare SHA-256"
	@echo "  make release  Reproducible build + test + check + sums + hash gate"
	@echo "  make clean    Remove v$(VERSION) build output"
	@echo "  make version  Show version"