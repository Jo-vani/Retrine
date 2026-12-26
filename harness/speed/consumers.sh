#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
src="$here/../../tweak/Sources"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Shared/AudioEffects/AudioEffects.x" > "$out/AudioEffects.inc"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Shared/Sing/Sing.x" > "$out/Sing.inc"
"${THEOS:-$HOME/theos}/bin/logos.pl" -c generator=internal "$src/Shared/AutoMix/SGTransitionCommands.x" > "$out/commands.m"
sdk=$(xcrun --sdk macosx --show-sdk-path)
xcrun clang -target "$(uname -m)-apple-ios17.0-macabi" -fobjc-arc -g -fsanitize=address \
    -DTEST_EFFECTS -isysroot "$sdk" -iframework "$sdk/System/iOSSupport/System/Library/Frameworks" \
    -I"$out" -I"$src" -I"$src/Shared/AudioEffects" -Wno-deprecated-declarations \
    "$here/consumers.m" \
    -framework UIKit -framework Foundation -framework AVFoundation -framework AudioToolbox \
    -o "$out/check-effects"
"$out/check-effects"
xcrun clang -target "$(uname -m)-apple-ios17.0-macabi" -fobjc-arc -g -fsanitize=address \
    -DTEST_SING -isysroot "$sdk" -iframework "$sdk/System/iOSSupport/System/Library/Frameworks" \
    -I"$out" -I"$src" -I"$src/Shared/Sing" -Wno-deprecated-declarations -Wno-objc-property-implementation \
    "$here/consumers.m" "$src/Shared/Sing/SGSingEngine.m" "$src/Shared/Sing/SGSingCommands.m" \
    -I"$src/Shared/AutoMix" -DSG_WALL_CLOCK=fixtureTime -DSG_MEDIA_CLOCK=fixtureTime "$out/commands.m" \
    "$src/Shared/AutoMix/AutoMixEngine.m" "$src/Shared/AutoMix/SGAutoMixEngine.m" \
    "$src/Shared/AutoMix/SGTransitionFacts.m" "$src/Shared/AutoMix/SGTransitionActivity.m" \
    "$src/Shared/Sing/SGSingCache.m" "$src/Shared/Sing/SGSingMasks.m" "$src/Core/SGDataRoot.m" -lz \
    "$src/Shared/Sing/SGSingStage.m" "$src/Shared/Sing/SingParts.m" \
    -framework UIKit -framework Foundation -framework AVFoundation -framework AudioToolbox -framework Accelerate -framework CoreML -framework MediaPlayer \
    -o "$out/check-sing"
CFFIXED_USER_HOME="$out" "$out/check-sing"
