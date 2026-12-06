# SmoothROM LXX521 Makefile
# v2.5.0 "Liquid Glass SystemUI"
#
# Usage:
#   make build    build every v2.5.0 KernelSU ZIP + checksums
#   make test     static validation of modules, scripts and overlay packs
#   make check    verify built ZIPs (integrity, layout, versions)
#   make sums     write SHA256SUMS.txt for all release artifacts
#   make release  build + test + check + sums
#   make clean    remove v2.5.0 build output only (older releases untouched)
#
# Previous releases remain reproducible from their git tags
# (v2.2.3-fix, v2.2.4, ...). Their module sources are never modified here.

SHELL := /bin/bash
ROOT_DIR := $(CURDIR)
VERSION := $(shell cat VERSION 2>/dev/null || echo "unknown")
VERSION_CODE := $(shell cat VERSION 2>/dev/null | tr -d '.')0
DATE := $(shell date +%Y%m%d)

OUT_DIR := $(ROOT_DIR)/out
# Single runtime library copied into every module ZIP. Keep the dynamic-palette
# disable list in srom_fix_dynamic_palette covering BOTH com.android.systemui:*
# and android:* overlays; tests/run.sh enforces the six-entry list.
LIB := $(ROOT_DIR)/lib/srom_lib.sh

V240_MODULES := \
	smoothrom240-systemui \
	smoothrom240-lockscreen \
	smoothrom240-statusbar \
	smoothrom240-controlcenter \
	smoothrom240-battery \
	smoothrom240-visual \
	smoothrom240-soundanim \
	smoothrom240-gestures \
	all-in-one-v240

.PHONY: all build build-v240 test check sums release clean lint version help \
        legacy-notes

all: build

version:
	@echo "Version: $(VERSION)"
	@echo "Version Code: $(VERSION_CODE)"

# --------------------------------------------------------------------------
# Build
# --------------------------------------------------------------------------
build: build-v240

build-v240:
	@set -e; \
	for m in $(V240_MODULES); do \
	  case $$m in \
	    smoothrom240-systemui)      label=SystemUI_Ultimate ;; \
	    smoothrom240-lockscreen)    label=iOS_LockScreen ;; \
	    smoothrom240-statusbar)     label=iOS_StatusBar ;; \
	    smoothrom240-controlcenter) label=iOS_ControlCenter ;; \
	    smoothrom240-battery)       label=iOS_Battery ;; \
	    smoothrom240-visual)        label=iOS_Visual_Assets ;; \
	    smoothrom240-soundanim)     label=iOS_Sounds_BootAnimation ;; \
	    smoothrom240-gestures)      label=iOS_Gestures ;; \
	    all-in-one-v240)            label=ALL_IN_ONE ;; \
	    *) echo "unknown module $$m"; exit 1 ;; \
	  esac; \
	  zipname="LXX521_SmoothROM_v$(VERSION)_$${label}_KSU.zip"; \
	  echo "==> building $$zipname"; \
	  rm -rf "$(OUT_DIR)/$$m"; \
	  mkdir -p "$(OUT_DIR)/$$m"; \
	  cp -a "modules/$$m/." "$(OUT_DIR)/$$m/"; \
	  rm -rf "$(OUT_DIR)/$$m/out" "$(OUT_DIR)/$$m"/*.zip "$(OUT_DIR)/$$m"/*.sha256; \
	  mkdir -p "$(OUT_DIR)/$$m/system/bin"; \
	  cp "$(LIB)" "$(OUT_DIR)/$$m/system/bin/srom_lib.sh"; \
	  chmod 0755 "$(OUT_DIR)/$$m/system/bin/srom_lib.sh"; \
	  chmod 0755 "$(OUT_DIR)/$$m/service.sh" "$(OUT_DIR)/$$m/customize.sh" \
	             "$(OUT_DIR)/$$m/uninstall.sh" 2>/dev/null || true; \
	  sed -i "s|^version=.*|version=v$(VERSION)|; s|^versionCode=.*|versionCode=$(VERSION_CODE)|" \
	    "$(OUT_DIR)/$$m/module.prop"; \
	  if [ "$$m" = "all-in-one-v240" ]; then \
	    mkdir -p "$(OUT_DIR)/$$m/system/media" "$(OUT_DIR)/$$m/assets/sounds"; \
	    cp -a modules/smoothrom240-visual/system/media/wallpapers "$(OUT_DIR)/$$m/system/media/"; \
	    cp -a modules/smoothrom240-soundanim/system/media/bootanimation.zip "$(OUT_DIR)/$$m/system/media/"; \
	    cp -a modules/smoothrom240-soundanim/assets/sounds/. "$(OUT_DIR)/$$m/assets/sounds/"; \
	    cp -a modules/smoothrom240-gestures/assets/gestures.conf.sample "$(OUT_DIR)/$$m/assets/"; \
	    cp -a modules/smoothrom240-visual/install-fonts.sh "$(OUT_DIR)/$$m/"; \
	    mkdir -p "$(OUT_DIR)/$$m/assets"; \
	    cp -a modules/smoothrom240-visual/assets/fonts "$(OUT_DIR)/$$m/assets/"; \
	    cp -a modules/smoothrom240-visual/assets/icons "$(OUT_DIR)/$$m/assets/"; \
	    chmod 0755 "$(OUT_DIR)/$$m/install-fonts.sh"; \
	  fi; \
	  (cd "$(OUT_DIR)/$$m" && zip -q -r -X "$(ROOT_DIR)/$$zipname" .); \
	  sha256sum "$$zipname" > "$$zipname.sha256"; \
	  printf '    %s  (%s)\n' "$$zipname" "$$(du -h "$$zipname" | cut -f1)"; \
	done
	@echo "Build complete: $(words $(V240_MODULES)) ZIPs."

# --------------------------------------------------------------------------
# Validation
# --------------------------------------------------------------------------
test:
	@sh tests/run.sh

lint:
	@if command -v shellcheck >/dev/null 2>&1; then \
	  shellcheck -s sh lib/srom_lib.sh modules/*/service.sh modules/*/uninstall.sh \
	    modules/*/customize.sh modules/*/install-fonts.sh tests/run.sh; \
	else echo "shellcheck not installed - skipped"; fi

check:
	@sh tests/check_zips.sh

sums:
	@rm -f SHA256SUMS.txt
	@for z in LXX521_SmoothROM_v$(VERSION)_*_KSU.zip; do \
	  [ -f "$$z" ] || continue; \
	  sha256sum "$$z" >> SHA256SUMS.txt; \
	done
	@echo "Wrote SHA256SUMS.txt:"; cat SHA256SUMS.txt

release: build test sums check
	@echo ""
	@echo "Release artifacts ready (v$(VERSION)):"
	@ls -1 LXX521_SmoothROM_v$(VERSION)_*_KSU.zip

clean:
	@rm -rf "$(OUT_DIR)"
	@rm -f LXX521_SmoothROM_v$(VERSION)_*_KSU.zip LXX521_SmoothROM_v$(VERSION)_*_KSU.zip.sha256
	@rm -f SHA256SUMS.txt
	@echo "Cleaned v$(VERSION) build output (older releases untouched)."

legacy-notes:
	@echo "Previous releases are preserved by tag and branch:"
	@git tag --list 'v2.2*' | sort
	@git branch --list | sed 's/^/  /'

help:
	@echo "SmoothROM LXX521 Makefile - v2.5.0 Device Validation"
	@echo ""
	@echo "  make build    Build all v2.5.0 KernelSU ZIPs"
	@echo "  make test     Static validation (syntax, module.prop, packs, safety)"
	@echo "  make check    Verify built ZIP integrity and layout"
	@echo "  make sums     Generate SHA256SUMS.txt"
	@echo "  make release  build + test + check + sums"
	@echo "  make clean    Remove v2.5.0 build output"
	@echo "  make version  Show version"
