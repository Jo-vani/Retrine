# Entry points; the real work is in scripts/. IPA defaults to the release base, Spotify 9.2.6, when it is in
# ipa/, and otherwise to a single unambiguous fallback.
IPA ?= $(firstword $(wildcard ipa/Spotify-9.2.6.ipa))

# What goes on the phone is the mod alone. FLEX is the inspector `make trees` reads the screens
# through, so it rides along only when it is asked for: make install FLEX=1. (A make target cannot
# take --flex; make would read that as an option of its own.)
FLEX ?= 0
FLEX_ARG := $(if $(filter 0,$(FLEX)),--no-flex,)
WIREGUARD ?= 1
export WIREGUARD
CLOVER ?= 1
export CLOVER
PIXIE ?= 1
export PIXIE
ifeq ($(origin IPA),file)
# Explicit IPA= and environment inputs still win over the Pixie primary target and worktree fallback.
ifeq ($(PIXIE),1)
PIXIE_PRIMARY_IPA := $(shell p="$$(python3 -B NativeDownloads/tools/pixie_target.py --primary-ipa)"; [ -f "$$p" ] && printf '%s\n' "$$p")
endif
ifneq ($(PIXIE_PRIMARY_IPA),)
IPA := $(PIXIE_PRIMARY_IPA)
else
IPA := $(shell python3 -B scripts/local_paths.py --default-ipa Spotify-9.2.6.ipa)
endif
endif
export IPA
PIXIE_ARG := $(if $(filter 1,$(PIXIE)),--pixie,--no-pixie)
NO_PLUGINS ?= 0
NO_PLUGINS_ARG := $(if $(filter 1,$(NO_PLUGINS)),--no-plugins,)
ICON_PACK ?=
ICON_PACK_ARG := $(if $(ICON_PACK),--icon-pack "$(ICON_PACK)",)

# A local install is renamed and re-iconed so it is told apart from the released app on the home
# screen.
DEV_NAME ?= spoti.dev
DEV_ICON ?= docs/icon.png

.PHONY: build release install quick trees session log flags check check-harnesses
build:    ## FLEX + glass IPA into out/
	./scripts/pipeline.sh $${IPA:+"$$IPA"} $(PIXIE_ARG) $(NO_PLUGINS_ARG) $(ICON_PACK_ARG)
release:  ## Pixie IPA by default (PIXIE=0 to exclude), no FLEX; PREBUILT=<kit dir> assembles from a prebuilt kit (Linux too)
	./scripts/pipeline.sh $${IPA:+"$$IPA"} --no-flex $(PIXIE_ARG) $(NO_PLUGINS_ARG) $(ICON_PACK_ARG) $${PREBUILT:+--prebuilt "$$PREBUILT"}
install:  ## build, sign with your certificate, push to the phone on USB (FLEX=1 to take FLEX too)
	./scripts/pipeline.sh $${IPA:+"$$IPA"} --install $(FLEX_ARG) $(PIXIE_ARG) $(NO_PLUGINS_ARG) $(ICON_PACK_ARG) --name "$(DEV_NAME)" --icon "$(DEV_ICON)" -o out/spoti.dev.ipa
quick:    ## a tweak-only change into the app the last build made: rebuild, sign, install in seconds
	./scripts/quick.sh
check:    ## source checks and SDK compatibility
	./scripts/check-layers.sh
	./scripts/check-strings.py
	./scripts/check-repo-rules.py
	python3 -B scripts/check-platform.py
	bash scripts/check-sdk.sh
check-harnesses: ## run registered host harnesses without starting simulators
	python3 -B -c 'import runpy; p=runpy.run_path("scripts/harness-plan.py"); raise SystemExit(p["main"](["run", "--names", *[h["name"] for h in p["HARNESSES"] if not p["is_simulator_harness"](h)]]))'
trees:    ## record per-screen view trees into trees/ (needs a FLEX build on the phone)
	./scripts/record-trees.py
session:  ## record clean trees screen by screen into trees/clean/, Enter per snapshot, n for the next screen (SCREENS="playlist artist" for some)
	./scripts/record-session.py $(SCREENS)
log:     ## stream the tweak's log lines from the phone
	./scripts/dump-log.sh
flags:    ## regenerate out/flags.plist, Spotify's remote-config flags, from the IPA
	./scripts/extract-flags.py $${IPA:+"$$IPA"}
