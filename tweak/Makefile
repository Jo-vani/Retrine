TARGET := iphone:clang:latest:16.0
ARCHS := arm64
FINALPACKAGE := 1
# Logos's .x.m output is kept: an .x object depends on it, and Theos otherwise deletes it after compiling,
# so every .x file would compile again on every build.
KEEP_LOGOS_INTERMEDIATES := 1

# version.txt at the repo root is the one version, bumped by Release Please's release PR. Theos
# stamps PACKAGE_VERSION into the .deb (control has no Version line) and reads it while common.mk
# loads, so it is set above the include.
SG_VERSION := $(or $(shell cat ../version.txt 2>/dev/null),0.0.0)
# A pre-release's hyphen becomes a tilde in the .deb, so dpkg sorts 1.0.0~beta.1 before 1.0.0.
PACKAGE_VERSION := $(subst -,~,$(SG_VERSION))

include $(THEOS)/makefiles/common.mk

# The dSYM Theos makes after linking is never shipped; skip debug info and dsymutil on release builds unless KEEP_DSYM=1.
KEEP_DSYM ?= 0
ifeq ($(FINALPACKAGE),1)
ifneq ($(KEEP_DSYM),1)
ifeq ($(findstring DEBUG,$(THEOS_SCHEMA)),)
DEBUGFLAG :=
SWIFT_DEBUGFLAG :=
TARGET_DSYMUTIL :=
endif
endif
endif

# Theos defaults Swift WMO to -num-threads 1; use available CPU threads instead.
ifeq ($(SHOULD_STRIP),$(_THEOS_TRUE))
SG_JOBS := $(or $(shell sysctl -n hw.ncpu 2>/dev/null || nproc 2>/dev/null),4)
SWIFT_OPTFLAG := -O -whole-module-optimization -num-threads $(SG_JOBS)
endif

# The What's new sheet's text, this version's section of CHANGELOG.md, as a gitignored header that
# App/Onboarding/WhatsNew.m reads. A copy of tweak/ without the scripts beside it builds without it.
ifneq ($(wildcard ../scripts/whats-new.sh),)
$(shell ../scripts/whats-new.sh $(SG_VERSION) ../CHANGELOG.md Sources/App/Onboarding/SGWhatsNewNotes.h)
endif

TWEAK_NAME := spotifyglass

# Existing worktrees may still contain a generated source table.
spotifyglass_FILES := $(shell find Sources -name '*.m' -o -name '*.x' -o -name '*.swift' | sort)
spotifyglass_FILES := $(filter-out Sources/Shared/Flags/SGFlagList.m,$(spotifyglass_FILES))
spotifyglass_SWIFT_BRIDGING_HEADER := Sources/Shared/SGSwiftBridge.h
WIREGUARD ?= 0
ifneq ($(WIREGUARD),1)
spotifyglass_FILES := $(filter-out Sources/Shared/WireGuard/%,$(spotifyglass_FILES))
endif
spotifyglass_CFLAGS := -fobjc-arc -ISources
# The phone driver (Diagnostics/Driver.m) goes only into builds that carry FLEX: scripts/pipeline.sh sets
# SG_DRIVER=1 for those, and every other build (make release, the release workflow's .deb) leaves it out.
SG_DRIVER ?= 0
spotifyglass_CFLAGS += -DSG_DRIVER=$(SG_DRIVER)
spotifyglass_FRAMEWORKS := UIKit AuthenticationServices CoreBluetooth QuartzCore UniformTypeIdentifiers PhotosUI MediaPlayer CoreImage AudioToolbox AVFoundation AVKit CoreMedia CoreVideo CoreHaptics Accelerate CoreMotion CoreML CoreText OSLog Metal ReplayKit
# zlib unpacks KuGou's KRC lyrics (Shared/LyricsSources/KuGou.m).
spotifyglass_LIBRARIES := z sqlite3
spotifyglass_FRAMEWORKS += Vision ImageIO NaturalLanguage Network Security
# Runtime swizzling instead of Substrate so the dylib has no extra dependency inside the IPA.
spotifyglass_LOGOS_DEFAULT_GENERATOR := internal

# The audio effects' third-party C (vendor/audio: libbs2b, WDL's EEL2) is built by its own Makefile into a
# static library with its own flags, out of this one's -Werror and with its symbols hidden, into
# vendor/audio/build/ios/, which `clean` leaves alone and later builds only update. Listed as an object file
# it is a prerequisite of the link and linked in; only the two files using it see its headers.
SG_AUDIO := ../vendor/audio
spotifyglass_OBJ_FILES := $(SG_AUDIO)/build/ios/libsgaudio.a
Sources/Shared/AudioEffects/SGDSPCrossfeed.m_CFLAGS := -isystem $(SG_AUDIO)/libbs2b
Sources/Shared/AudioEffects/SGDSPLiveprog.m_CFLAGS := -isystem $(SG_AUDIO)/wdl/eel2

after-stage::
	@cp ../vendor/zsign/LICENSE "$(THEOS_STAGING_DIR)$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/Application Support/Retrine.bundle/Zsign-LICENSE.txt"

CLOVER ?= 1
ifeq ($(CLOVER),1)
SG_CLOVER := ../vendor/clover-wgsl
spotifyglass_CFLAGS += -DSG_CLOVER=1
spotifyglass_OBJ_FILES += $(SG_CLOVER)/build/ios/libclover_wgsl.a
Sources/Shared/ShaderPort/Draft.m_CFLAGS := -I$(SG_CLOVER)/include
spotifyglass.all.tweak.variables: sg-clover
.PHONY: sg-clover
sg-clover:
	@bash $(SG_CLOVER)/build-ios.sh

after-stage::
	@cp $(SG_CLOVER)/THIRD_PARTY_LICENSES.txt "$(THEOS_STAGING_DIR)$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/Application Support/Retrine.bundle/Clover-THIRD_PARTY_LICENSES.txt"
	@cp -R CloverShaders "$(THEOS_STAGING_DIR)$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/Application Support/Retrine.bundle/"
else
spotifyglass_FILES := $(filter-out Sources/Shared/ShaderPort/% Sources/Redesigned/ShaderPort/%,$(spotifyglass_FILES))
endif

ifeq ($(WIREGUARD),1)
spotifyglass_FRAMEWORKS += CoreFoundation
SG_WIREGUARD_DYLIB := ../WireGuard/build/libsgwg.dylib
SG_WIREGUARD_DEPS := Sources/Shared/WireGuard/SGWGBridge.h $(shell find ../WireGuard -path ../WireGuard/build -prune -o -type f \( -name '*.go' -o -name '*.c' -o -name '*.h' -o -name 'go.mod' -o -name 'go.sum' -o -name 'build-ios.sh' \) -print | sort)
spotifyglass.all.tweak.variables: $(SG_WIREGUARD_DYLIB)
$(SG_WIREGUARD_DYLIB): $(SG_WIREGUARD_DEPS)
	@bash ../WireGuard/build-ios.sh

after-stage::
	@cp ../WireGuard/build/libsgwg.dylib "$(THEOS_STAGING_DIR)$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/MobileSubstrate/DynamicLibraries/"
	@mkdir -p "$(THEOS_STAGING_DIR)$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/Application Support/Retrine.bundle"
	@cp ../WireGuard/THIRD_PARTY_LICENSES.txt "$(THEOS_STAGING_DIR)$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/Application Support/Retrine.bundle/WireGuard-THIRD_PARTY_LICENSES.txt"
endif

include $(THEOS_MAKE_PATH)/tweak.mk

# Theos caches objects by flags and does not relink when switching back to
# already-built objects or when a source file is removed. Tracking the build
# mode and sorted source list forces a relink from current objects without clean.
ifeq ($(THEOS_CURRENT_INSTANCE),spotifyglass)
# Per-source flags don't enter Theos's object tag. Stamp their values and
# reject header uses, which would require tracking transitive consumers.
SG_MACROS := $(shell find Sources -type f -exec awk '/^[[:space:]]*\/\// {next} /SG_VERSION/ {print "version:" FILENAME} /SG_WIREGUARD/ {print "wg:" FILENAME}' {} +)
ifneq ($(.SHELLSTATUS),0)
$(error Cannot scan build macros)
endif
SG_UNSUPPORTED := $(filter-out %.m %.x,$(SG_MACROS))
ifneq ($(SG_UNSUPPORTED),)
$(error Build macros must be used directly in .m or .x files: $(sort $(SG_UNSUPPORTED)))
endif
SG_VERSION_FILES := $(sort $(patsubst version:%,%,$(filter version:%,$(SG_MACROS))))
SG_WG_FILES := $(sort $(patsubst wg:%,%,$(filter wg:%,$(SG_MACROS))))
$(foreach file,$(SG_VERSION_FILES),$(eval $(file)_CFLAGS += -DSG_VERSION=\"$(SG_VERSION)\"))
ifeq ($(WIREGUARD),1)
$(foreach file,$(SG_WG_FILES),$(eval $(file)_CFLAGS += -DSG_WIREGUARD=1))
endif

$(patsubst %,$(THEOS_OBJ_DIR)/%.$(_THEOS_OBJ_FILE_TAG).o,$(SG_VERSION_FILES)): $(THEOS_OBJ_DIR)/.version
$(patsubst %,$(THEOS_OBJ_DIR)/%.$(_THEOS_OBJ_FILE_TAG).o,$(SG_WG_FILES)): $(THEOS_OBJ_DIR)/.wireguard
$(THEOS_OBJ_DIR)/.version: private value := $(SG_VERSION)
$(THEOS_OBJ_DIR)/.wireguard: private value := $(WIREGUARD)
$(THEOS_OBJ_DIR)/.version $(THEOS_OBJ_DIR)/.wireguard: sg-link-mode
	@mkdir -p "$(THEOS_OBJ_DIR)"
	@printf '%s\n' "$(value)" | cmp -s - "$@" || printf '%s\n' "$(value)" > "$@"

# A removed Swift source is no longer a prerequisite. Refresh the output map
# that drives Theos's .swift-stamp and thus the whole-module compile.
.PHONY: sg-swift-sources
$(THEOS_OBJ_DIR)/.swift-sources: sg-swift-sources
	@mkdir -p "$(THEOS_OBJ_DIR)"
	@printf '%s\n' $(sort $(SWIFT_FILES)) | cmp -s - "$@" || printf '%s\n' $(sort $(SWIFT_FILES)) > "$@"
$(THEOS_OBJ_DIR)/output-file-map.$(_THEOS_OBJ_FILE_TAG).json: $(THEOS_OBJ_DIR)/.swift-sources

.PHONY: sg-link-mode
$(THEOS_OBJ_DIR)/.link-mode: sg-link-mode
	@mkdir -p "$(THEOS_OBJ_DIR)"
	@printf '%s\n' "$(WIREGUARD):$(SG_DRIVER):$(CLOVER)" $(sort $(spotifyglass_FILES)) | cmp -s - "$@" || printf '%s\n' "$(WIREGUARD):$(SG_DRIVER):$(CLOVER)" $(sort $(spotifyglass_FILES)) > "$@"
$(THEOS_OBJ_DIR)/spotifyglass.dylib $(THEOS_OBJ_DIR)/spotifyglass.dylib.$(_THEOS_OUT_FILE_TAG).unsigned: private .EXTRA_PREREQS := $(THEOS_OBJ_DIR)/.link-mode
endif

# The library is brought up to date before the tweak's instance builds, so the link finds it current.
spotifyglass.all.tweak.variables: sg-audio
.PHONY: sg-audio
sg-audio:
	@$(MAKE) --no-print-directory -C $(SG_AUDIO) PLATFORM=ios

# A copy of tweak/ made without the scripts beside it builds unchecked.
before-all::
	@if [ -x ../scripts/check-layers.sh ]; then ../scripts/check-layers.sh Sources; fi
	@if [ -d ../scripts ]; then ../scripts/check-repo-rules.py --tweak-only; fi
