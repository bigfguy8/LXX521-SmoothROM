# SmoothROM LXX521 Makefile
# v3.0.0 "Fresh Start"
#
# Usage:
#   make build    build v3.0.0 ALL_IN_ONE KernelSU ZIP + checksum
#   make test     static validation of modules, scripts and overlay packs
#   make check    verify built ZIP (integrity, layout, versions)
#   make sums     write SHA256SUMS.txt for release artifact
#   make release  build + test + check + sums
#   make clean    remove v3.0.0 build output only
#
# Single artifact: LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip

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

# Single module: ALL_IN_ONE
MODULE_DIR := all-in-one-v300
ZIP_NAME := LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip

.PHONY: all build test check sums release clean lint version help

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
	(cd "$(OUT_DIR)/$(MODULE_DIR)" && zip -q -r -X "$(ROOT_DIR)/$$zipname" .); \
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

lint:
	@set -e; \
	if command -v shellcheck >/dev/null 2>&1; then \
	  shellcheck -S warning -x -s sh lib/srom_lib.sh modules/all-in-one-v300/*.sh \
	    modules/smoothrom240-*/*.sh tests/*.sh; \
	  shellcheck -S warning -x -s bash build.sh verify_flash.sh; \
	  echo "shellcheck passed"; \
	else echo "shellcheck not installed - skipped"; fi

check:
	@sh tests/check_zips.sh

sums:
	@test -f "LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip" || { \
	  echo "ERROR: missing LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip - run 'make build'" >&2; exit 1; \
	}
	@rm -f SHA256SUMS.txt
	@sha256sum "LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip" > SHA256SUMS.txt
	@echo "Wrote SHA256SUMS.txt:"; cat SHA256SUMS.txt

release: build test sums check
	@echo ""
	@echo "Release artifact ready (v$(VERSION)):"
	@ls -1 LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip

clean:
	@rm -rf "$(OUT_DIR)"
	@rm -f LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip.sha256
	@rm -f SHA256SUMS.txt
	@echo "Cleaned v$(VERSION) build output."

help:
	@echo "SmoothROM LXX521 Makefile - v3.0.0 Fresh Start"
	@echo ""
	@echo "  make build    Build v3.0.0 ALL_IN_ONE KernelSU ZIP"
	@echo "  make test     Static validation (syntax, module.prop, packs, safety)"
	@echo "  make check    Verify built ZIP integrity and layout"
	@echo "  make sums     Generate SHA256SUMS.txt"
	@echo "  make release  build + test + check + sums"
	@echo "  make clean    Remove v3.0.0 build output"
	@echo "  make version  Show version"