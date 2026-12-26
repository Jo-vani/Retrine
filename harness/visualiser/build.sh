#!/bin/sh
# Builds the Visualizer's spectrum check for the Mac: SGRSpectrum.m as the tweak compiles it, under main.m.
set -e
cd "$(dirname "$0")"
mkdir -p build
xcrun --sdk macosx clang -std=c11 -Wall -Wextra -Werror clover-cues.c -o build/clover-cues
build/clover-cues
xcrun --sdk macosx clang -std=c11 -Wall -Wextra -Werror lyric-audio.c -o build/lyric-audio
build/lyric-audio
xcrun --sdk macosx clang -fobjc-arc -O2 -Wall -Werror -I ../../tweak/Sources -framework Foundation -framework Accelerate \
    main.m ../../tweak/Sources/Redesigned/Player/SGRSpectrum.m -o build/spectrum
echo "built build/spectrum"
