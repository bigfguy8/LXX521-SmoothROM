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

SHELL := /bin/bash
ROOT_DIR := $(CURDIR)
VERSION := $(shell cat VERSION 2>/dev/null || echo "unknown")
VERSION_CODE := $(shell cat VERSION 2>/dev/null | tr -d '.')0
DATE := $(shell date +%Y%m%d)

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
	zipname="LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip"; \
	echo "==> building $$zipname"; \
	rm -rf "$(OUT_DIR)/$(MODULE_DIR)"; \
	mkdir -p "$(OUT_DIR)/$(MODULE_DIR)"; \
	cp -a "modules/all-in-one-v300/." "$(OUT_DIR)/all-in-one-v300/"; \
	rm -rf "$(OUT_DIR)/all-in-one-v300/out" "$(OUT_DIR)/all-in-one-v300"/*.zip "$(OUT_DIR)/all-in-one-v300"/*.sha256; \
	mkdir -p "$(OUT_DIR)/all-in-one-v300/system/bin"; \
	cp "$(LIB)" "$(OUT_DIR)/all-in-one-v300/system/bin/srom_lib.sh"; \
	chmod 0755 "$(OUT_DIR)/all-in-one-v300/system/bin/srom_lib.sh"; \
	chmod 0755 "$(OUT_DIR)/all-in-one-v300/service.sh" "$(OUT_DIR)/all-in-one-v300/customize.sh" \
	           "$(OUT_DIR)/all-in-one-v300/uninstall.sh" 2>/dev/null || true; \
	sed -i "s|^version=.*|version=v$(VERSION)|; s|^versionCode=.*|versionCode=$(VERSION_CODE)|" \
	  "$(OUT_DIR)/all-in-one-v300/module.prop"; \
	mkdir -p "$(OUT_DIR)/all-in-one-v300/system/media" "$(OUT_DIR)/all-in-one-v300/assets/sounds"; \
	cp -a modules/all-in-one-v300/system/media/wallpapers "$(OUT_DIR)/all-in-one-v300/system/media/"; \
	cp -a modules/all-in-one-v300/system/media/bootanimation.zip "$(OUT_DIR)/all-in-one-v300/system/media/"; \
	cp -a modules/all-in-one-v300/assets/sounds/. "$(OUT_DIR)/all-in-one-v300/assets/sounds/"; \
	cp -a modules/all-in-one-v300/assets/gestures.conf.sample "$(OUT_DIR)/all-in-one-v300/assets/"; \
	cp -a modules/all-in-one-v300/install-fonts.sh "$(OUT_DIR)/all-in-one-v300/"; \
	mkdir -p "$(OUT_DIR)/all-in-one-v300/assets"; \
	cp -a modules/all-in-one-v300/assets/fonts "$(OUT_DIR)/all-in-one-v300/assets/"; \
	cp -a modules/all-in-one-v300/assets/icons "$(OUT_DIR)/all-in-one-v300/assets/"; \
	chmod 0755 "$(OUT_DIR)/all-in-one-v300/install-fonts.sh"; \
	(cd "$(OUT_DIR)/all-in-one-v300" && zip -q -r -X "$(ROOT_DIR)/LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip" .); \
	sha256sum "LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip" > "LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip.sha256"; \
	printf '    %s  (%s)\n' "LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip" "$$(du -h "LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip" | cut -f1)"; \
	echo "Build complete: 1 ZIP."

# --------------------------------------------------------------------------
# Validation
# --------------------------------------------------------------------------
test:
	@sh tests/run.sh

lint:
	@if command -v shellcheck >/dev/null 2>&1; then \
	  shellcheck -s sh lib/srom_lib.sh modules/all-in-one-v300/service.sh modules/all-in-one-v300/uninstall.sh \
	    modules/all-in-one-v300/customize.sh modules/all-in-one-v300/install-fonts.sh tests/run.sh; \
	else echo "shellcheck not installed - skipped"; fi

check:
	@sh tests/check_zips.sh

sums:
	@rm -f SHA256SUMS.txt
	@for z in LXX521_SmoothROM_v$(VERSION)_ALL_IN_ONE_KSU.zip; do \
	  [ -f "$$z" ] || continue; \
	  sha256sum "$$z" >> SHA256SUMS.txt; \
	done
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

version:
	@echo "Version: $(VERSION)"
	@echo "Version Code: $(VERSION_CODE)"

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