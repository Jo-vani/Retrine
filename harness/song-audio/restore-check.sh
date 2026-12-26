#!/bin/sh
set -eu
here=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$here/../../tweak/Sources" && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
export CFFIXED_USER_HOME="$out"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "${SPEED_SOURCE:-$src/Shared/Player/SpeedPitch.x}" > "$out/SpeedPitch.gen.m"
sdk=$(xcrun --sdk macosx --show-sdk-path)
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Shared/Player/SpeedPitchMenu.x" > "$out/Menu.gen.m"
sed -n '/^#pragma mark - the render thread$/,/^#pragma mark - Spotify.s audio thread$/p' "$src/Shared/Sing/Sing.x" > "$out/SingStage.inc"
target="$(uname -m)-apple-ios17.0-macabi"
xcrun clang -target "$target" -isysroot "$sdk" -fobjc-arc \
    -DAudioComponentInstanceNew=RestoreCreate -DAudioUnitSetParameter=RestoreParameter -DAudioUnitReset=RestoreReset \
    -c "$src/Shared/Player/SGTimePitch.m" -o "$out/dsp.o"
xcrun clang -target "$target" -isysroot "$sdk" -iframework "$sdk/System/iOSSupport/System/Library/Frameworks" \
    -fobjc-arc -Wno-deprecated-declarations -I"$out" -I"${SONGS_DIR:-$src/Shared/Player}" -I"$src/Shared/Player" -I"$src" \
    "$here/restore-check.m" "$src/Shared/Lossless/SGPCMReplacement.m" "$out/Menu.gen.m" "$src/Core/SGViewTree.m" "$here/../shared/lyrics-pip-disabled.m" "$out/dsp.o" \
    "$here/../shared/player-panel-disabled.m" \
    "$src/Shared/Player/SGTrimSilence.m" -framework Accelerate \
    "$here/packed-sing.m" "$src/Shared/Sing/SGSingEngine.m" "$src/Shared/Sing/SGSingStage.m" \
    "$src/Shared/Sing/SGSingSeparator.m" "$src/Shared/Sing/SGSingMasks.m" "$src/Shared/Sing/SGSingCache.m" \
    "$src/Core/SGDataRoot.m" -lz -framework CoreML \
    -framework AudioToolbox -framework Foundation -framework UIKit -framework QuartzCore -framework CoreGraphics -o "$out/restore"
for order in dj-mute report mixer manual packed packed-sing race rollback seek neutral anchor continuity notification follows direct reconnect commit-generation dormant; do
    "$out/restore" "dev.retrine.restore.$(basename "$out")" "$order"
done
