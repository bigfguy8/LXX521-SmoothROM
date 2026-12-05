# SmoothROM LXX521 Makefile
# Usage: make build, make test, make release, make clean

SHELL := /bin/bash
ROOT_DIR := $(shell pwd)
VERSION := $(shell cat VERSION 2>/dev/null || echo "unknown")
VERSION_CODE := $(shell echo $(VERSION) | sed 's/\.//g')0
DATE := $(shell date +%Y%m%d)

# Output directories
OUT_DIR := $(ROOT_DIR)/out
SMOOTHROM_OUT := $(OUT_DIR)/smoothrom
LIQUID_OUT := $(OUT_DIR)/liquid-glass
IOS_OUT := $(OUT_DIR)/ios-glass
BUNDLE_OUT := $(OUT_DIR)/glass-bundle

# Build artifacts (absolute paths)
SMOOTHROM_ZIP := $(ROOT_DIR)/LXX521_SmoothROM_$(DATE)_v$(VERSION)_full_features_ksu_module.zip
LIQUID_ZIP := $(ROOT_DIR)/LXX521_SystemUI_Liquid_Glass_v$(VERSION)_ksu.zip
IOS_ZIP := $(ROOT_DIR)/LXX521_iOS_Glass_Overlay_v1.0_ksu.zip
BUNDLE_ZIP := $(ROOT_DIR)/LXX521_Glass_Bundle_v$(VERSION)_ksu.zip

.PHONY: all build test clean release check lint version

all: build

version:
	@echo "Version: $(VERSION)"
	@echo "Version Code: $(VERSION_CODE)"

build: $(SMOOTHROM_ZIP) $(LIQUID_ZIP) $(IOS_ZIP) $(BUNDLE_ZIP)

$(SMOOTHROM_ZIP): modules/smoothrom/service.sh modules/smoothrom/module.prop
	@echo "Building SmoothROM module..."
	@rm -rf out/smoothrom
	@mkdir -p out/smoothrom/system/bin
	@VERSION_CODE=$$(echo $(VERSION) | sed 's/\.//g')0; \
	sed "s/version=v.*/version=v$(VERSION)/; s/versionCode=[0-9]*/versionCode=$$VERSION_CODE/" modules/smoothrom/module.prop > out/smoothrom/module.prop
	@cp modules/smoothrom/service.sh out/smoothrom/service.sh
	@chmod 755 out/smoothrom/service.sh
	@cp modules/smoothrom/*.sh out/smoothrom/system/bin/ 2>/dev/null || true
	@cp modules/smoothrom/*.txt out/smoothrom/system/bin/ 2>/dev/null || true
	@cp VERSION out/smoothrom/VERSION
	@cd out/smoothrom && zip -q -r "$(ROOT_DIR)/LXX521_SmoothROM_$(DATE)_v$(VERSION)_full_features_ksu_module.zip" . -x "*.git*"
	@sha256sum $(ROOT_DIR)/LXX521_SmoothROM_$(DATE)_v$(VERSION)_full_features_ksu_module.zip > $(ROOT_DIR)/LXX521_SmoothROM_$(DATE)_v$(VERSION)_full_features_ksu_module.zip.sha256
	@echo "Built: $(notdir $(SMOOTHROM_ZIP))"

$(LIQUID_ZIP):
	@echo "Building SystemUI Liquid Glass module..."
	@rm -rf out/liquid-glass
	@mkdir -p out/liquid-glass/system/bin
	@VERSION_CODE=$$(echo $(VERSION) | sed 's/\.//g')0; \
	sed "s/version=v.*/version=v$(VERSION)/; s/versionCode=[0-9]*/versionCode=$$VERSION_CODE/" modules/liquid-glass/module.prop > out/liquid-glass/module.prop
	@cp modules/liquid-glass/service.sh out/liquid-glass/service.sh
	@chmod 755 out/liquid-glass/service.sh
	@cp modules/liquid-glass/sdk_compat.sh modules/liquid-glass/tuning_compat.sh modules/liquid-glass/uninstall.sh out/liquid-glass/system/bin/
	@cd out/liquid-glass && zip -q -r "$(ROOT_DIR)/LXX521_SystemUI_Liquid_Glass_v$(VERSION)_ksu.zip" . -x "*.git*"
	@sha256sum $(ROOT_DIR)/LXX521_SystemUI_Liquid_Glass_v$(VERSION)_ksu.zip > $(ROOT_DIR)/LXX521_SystemUI_Liquid_Glass_v$(VERSION)_ksu.zip.sha256
	@echo "Built: $(notdir $(LIQUID_ZIP))"

$(IOS_ZIP):
	@echo "Building iOS Glass Overlay module..."
	@rm -rf out/ios-glass
	@mkdir -p out/ios-glass/system/bin
	@cp modules/ios-glass/module.prop modules/ios-glass/service.sh out/ios-glass/
	@chmod 755 out/ios-glass/service.sh
	@mkdir -p out/ios-glass/system/bin
	@cp modules/ios-glass/sdk_compat.sh modules/ios-glass/tuning_compat.sh modules/ios-glass/uninstall.sh out/ios-glass/system/bin/
	@cd out/ios-glass && zip -q -r "$(ROOT_DIR)/LXX521_iOS_Glass_Overlay_v1.0_ksu.zip" . -x "*.git*"
	@sha256sum $(ROOT_DIR)/LXX521_iOS_Glass_Overlay_v1.0_ksu.zip > $(ROOT_DIR)/LXX521_iOS_Glass_Overlay_v1.0_ksu.zip.sha256
	@echo "Built: $(notdir $(IOS_ZIP))"

$(BUNDLE_ZIP):
	@echo "Building Glass Bundle..."
	@rm -rf out/glass-bundle
	@mkdir -p out/glass-bundle/system/bin
	@VERSION_CODE=$$(echo $(VERSION) | sed 's/\.//g')0; \
	sed "s/version=v.*/version=v$(VERSION)/; s/versionCode=[0-9]*/versionCode=$$VERSION_CODE/" modules/glass-bundle/module.prop > out/glass-bundle/module.prop
	@cp modules/glass-bundle/service.sh modules/glass-bundle/sdk_compat.sh modules/glass-bundle/tuning_compat.sh modules/glass-bundle/uninstall.sh modules/glass-bundle/customize.sh out/glass-bundle/
	@chmod 755 out/glass-bundle/service.sh out/glass-bundle/customize.sh
	@mkdir -p out/glass-bundle/system/bin
	@cp modules/glass-bundle/sdk_compat.sh modules/glass-bundle/tuning_compat.sh modules/glass-bundle/uninstall.sh out/glass-bundle/system/bin/
	@cd out/glass-bundle && zip -q -r "$(ROOT_DIR)/LXX521_Glass_Bundle_v$(VERSION)_ksu.zip" . -x "*.git*"
	@sha256sum $(ROOT_DIR)/LXX521_Glass_Bundle_v$(VERSION)_ksu.zip > $(ROOT_DIR)/LXX521_Glass_Bundle_v$(VERSION)_ksu.zip.sha256
	@echo "Built: $(notdir $(BUNDLE_ZIP))"

test:
	@echo "Running syntax checks..."
	@for f in modules/smoothrom/*.sh modules/liquid-glass/*.sh modules/ios-glass/*.sh modules/glass-bundle/*.sh build.sh build_glass_bundle.sh build_liquid_glass.sh; do \
		sh -n $$f && echo "OK: $$f" || (echo "FAIL: $$f"; exit 1); \
	done
	@echo "All syntax checks passed."

lint:
	@echo "Running shellcheck (if available)..."
	@which shellcheck >/dev/null 2>&1 && shellcheck modules/smoothrom/*.sh modules/liquid-glass/*.sh modules/ios-glass/*.sh modules/glass-bundle/*.sh || echo "shellcheck not installed, skipping"

check:
	@echo "Verifying build artifacts..."
	@for zip in LXX521_SmoothROM_*_full_features_ksu_module.zip LXX521_SystemUI_Liquid_Glass_v*_ksu.zip LXX521_iOS_Glass_Overlay_v1.0_ksu.zip LXX521_Glass_Bundle_v*_ksu.zip; do \
		[ -f $$zip ] || (echo "Missing: $$zip"; exit 1); \
		sha256sum -c $$zip.sha256 2>/dev/null || (echo "Checksum mismatch: $$zip"; exit 1); \
		zip -T $$zip >/dev/null || (echo "Corrupt zip: $$zip"; exit 1); \
		echo "OK: $$zip"; \
	done
	@echo "All checks passed."

clean:
	@rm -rf out/
	@rm -f *.zip *.sha256
	@echo "Cleaned."

release: build check
	@echo "Release artifacts ready:"
	@ls -la *.zip *.sha256

help:
	@echo "SmoothROM LXX521 Makefile"
	@echo ""
	@echo "Targets:"
	@echo "  make build     - Build all module ZIPs"
	@echo "  make test      - Run syntax checks"
	@echo "  make lint      - Run shellcheck"
	@echo "  make check     - Verify build artifacts"
	@echo "  make clean     - Remove build artifacts"
	@echo "  make release   - Build + verify (release ready)"
	@echo "  make version   - Show version info"
	@echo ""
	@echo "Individual modules:"
	@echo "  make smoothrom   - Build main module only"
	@echo "  make liquid      - Build liquid-glass only"
	@echo "  make ios         - Build iOS glass only"
	@echo "  make bundle      - Build glass-bundle only"

smoothrom:
	@$(MAKE) LXX521_SmoothROM_$(DATE)_v$(VERSION)_full_features_ksu_module.zip

liquid: LXX521_SystemUI_Liquid_Glass_v$(VERSION)_ksu.zip
ios: LXX521_iOS_Glass_Overlay_v1.0_ksu.zip
bundle: LXX521_Glass_Bundle_v$(VERSION)_ksu.zip