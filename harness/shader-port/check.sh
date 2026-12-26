#!/bin/bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/../../tweak/Sources"
RUST="$HERE/../../vendor/clover-wgsl"
OUT="$HERE/build"
mkdir -p "$OUT"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
export SDKROOT="$SDK"
xcrun --sdk macosx clang -std=c11 -Wall -Werror -I"$SRC" "$HERE/bar-beats.c" -o "$OUT/bar-beats"
"$OUT/bar-beats"
cargo build --locked --manifest-path "$RUST/Cargo.toml" --target-dir "$RUST/build/target"
xcrun --sdk macosx clang -arch "$(uname -m)" -O1 -fobjc-arc -I"$HERE" -I"$SRC" -I"$RUST/include" \
    -framework AppKit -framework Metal -framework CoreGraphics -framework CoreText -framework ImageIO -framework Accelerate \
    "$HERE/check.m" "$SRC/Core/SGFileHash.m" "$SRC/Redesigned/Player/SGRSpectrum.m" "$RUST/build/target/debug/libclover_wgsl.a" -o "$OUT/clover-render"
"$OUT/clover-render" "${1:-$HERE/fixtures/lyrics}" "$RUST/tests/smoke.wgsl"

PORT="$SRC/Shared/ShaderPort"
ART="$SRC/Shared/AnimatedArtwork"
xcrun clang -target "$(uname -m)-apple-ios26.0-macabi" -isysroot "$SDK" \
    -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" -fobjc-arc -I"$SRC" \
    -framework UIKit -framework AVFoundation -framework CoreMedia -framework CoreVideo -framework QuartzCore \
    -framework Metal -framework CoreGraphics -framework CoreText -framework ImageIO -framework Accelerate \
    "$HERE/store.m" "$ART/SGMotionStore.m" "$ART/SGMotionTicket.m" "$SRC/Core/SGFileHash.m" \
    "$PORT/SGShaderPortSettings.m" "$PORT/SGPortInput.m" "$SRC/Redesigned/ShaderPort/SGRShaderElements.m" \
    "$PORT/Pack.m" "$PORT/Zip.m" -lz \
    "$SRC/Settings/SGSettingsIndex.m" "$SRC/Settings/SGSettingsSearch.m" \
    "$SRC/Settings/SGModPage.m" "$SRC/Settings/SGPictureCell.m" "$SRC/Settings/SGPage.m" "$SRC/Settings/SGRestartBar.m" "$SRC/Settings/SGPageStyle.m" "$SRC/Settings/SGGlowSwitch.m" \
    "$SRC/Core/SGPrefs.m" "$SRC/Core/SGFlagForce.m" "$SRC/Core/SGUIMode.m" "$SRC/Core/SGViewTree.m" \
    "$SRC"/Core/SG*Glass*.m -Wl,-dead_strip \
    -framework UniformTypeIdentifiers "$PORT/SGPortRenderer.m" "$PORT/SGPortLine.m" "$PORT/SGShaderPortClip.m" \
    -o "$OUT/clover-store"
home="$(mktemp -d)"
trap 'rm -rf "$home"' EXIT
python3 "$HERE/packs.py" "$home" "$HERE/../../tweak/CloverShaders/Fonts/space-mono/SpaceMono-Regular.ttf"
TMPDIR="$home" CFFIXED_USER_HOME="$home" __CFPREFERENCES_AVOID_DAEMON=1 \
    "$OUT/clover-store" "$home" "$HERE/fixtures/lyrics/workshop.json" "$HERE/../../tweak/CloverShaders" \
    "$HERE/../../tweak/layout/Library/Application Support/Retrine.bundle/CloverLyrics" \
    "$HERE/../../tweak/layout/Library/Application Support/Retrine.bundle/TabBarEffects"
OUT="$OUT/lock" sh "$HERE/../now-playing/build.sh" --clover
