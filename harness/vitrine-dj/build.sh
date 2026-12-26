#!/bin/sh
# Builds against this checkout's Retrine DJ as a Mac Catalyst binary, since SongMatch.m includes UIKit's headers.
set -e
cd "$(dirname "$0")"
mkdir -p build
S=../../tweak/Sources
# The mixing of the voice, as it is in SpeedPitchRender.inc, for talk.m.
sed -n '/^#pragma mark - the render thread: a voice over the music/,/^\/\/ On every started output/p' $S/Shared/Player/SpeedPitchRender.inc > build/voice.inc
# Use the shared wire formats without the Keychain, settings pages or network transports.
sed -n '/^NSArray.*\*SGLyricsIndexedRowsIn(/,/^}/p' $S/Shared/LyricsTranslation/AIServices.m > build/provider.inc
sed -n '/^static NSString \*unreadable(/,/^}/p; /^NSArray.*\*SGClaudeReplyIn(/,/^}/p; /^NSURLRequest \*SGClaudeRequest(/,/^}/p' $S/Shared/LyricsTranslation/ClaudeTranslate.m >> build/provider.inc
sed -n '/^NSURL \*SGOpenAICompletionURL(/,/^}/p; /^NSArray.*\*SGOpenAIReplyIn(/,/^}/p; /^NSArray.*\*SGLyricsAIArrayIn(/,/^}/p; /^NSArray.*\*SGLyricsAIListIn(/,/^}/p; /^NSURLRequest \*SGOpenAIRequest(/,/^}/p' $S/Shared/LyricsTranslation/OpenAITranslate.m >> build/provider.inc
SDK=$(xcrun --sdk macosx --show-sdk-path)
xcrun -sdk macosx clang -target arm64-apple-ios17.0-macabi -isysroot "$SDK" -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" \
    -fobjc-arc -O2 -Wall -Werror -Wno-format-extra-args -I $S -framework UIKit -framework Foundation -framework NaturalLanguage -framework AVFoundation -lz main.m queue.m talk.m memory.m match.m learn.m order.m phrases.m $S/Shared/VitrineDJ/SGDJKeeper.m \
    $S/Shared/VitrineDJ/SGDJSets.m $S/Shared/VitrineDJ/SGDJOrder.m $S/Shared/VitrineDJ/SGDJSeason.m $S/Shared/VitrineDJ/SGDJMoment.m $S/Shared/VitrineDJ/SGDJSinging.m $S/Shared/VitrineDJ/SGDJNotebook.m $S/Shared/VitrineDJ/SGDJLearning.m $S/Shared/VitrineDJ/SGDJTaste.m $S/Shared/VitrineDJ/SGDJMatch.m $S/Shared/VitrineDJ/SGDJLines.m $S/Shared/VitrineDJ/SGDJMemory.m $S/Shared/VitrineDJ/SGDJTalk.m $S/Shared/VitrineDJ/SGDJShow.m $S/Shared/VitrineDJ/SGDJRequest.m $S/Shared/VitrineDJ/SGDJPhrases.m $S/Shared/VitrineDJ/SGDJMessages.m \
    hybrid.m $S/Shared/VitrineDJ/EchoPlaylist.m $S/Shared/VitrineDJ/SGDJTasteFile.m \
    $S/Shared/ListeningStats/SGPlayLog.m $S/Shared/LyricsSources/SongMatch.m $S/Shared/AdBlock/Protobuf.m -o build/vitrine-dj
