#import <arpa/inet.h>
#import "Shared/ListeningStats/SGPlayLog.h"
#import "Shared/VitrineDJ/EchoPlaylist.h"
#import "Shared/VitrineDJ/SGDJTasteFile.h"
#import "Shared/VitrineDJ/SGDJNotebook.h"
#import "Shared/LyricsTranslation/AIServicesInternal.h"

NSString *SGL(NSString *key, NSString *english);
static NSString *const kBase = @"https://api.openai.com/v1";
static NSString *setting(NSString *key, NSString *fallback) { return fallback; }
#define storedKey(...) NSUUID.UUID.UUIDString
NSString *SGClaudeModel(void) { return @"test"; }
NSString *SGOpenAIModel(void) { return @"test"; }
NSString *SGLyricsAIThinkingLevel(SGLyricsAI service) { return nil; }
NSTimeInterval SGLyricsAIRequestTimeout(void) { return 30; }
NSUInteger SGLyricsAIProseOutputTokens(SGLyricsAI service) { return 0; }
#include "build/provider.inc"

static int failures;
#define CHECK(ok, name) do { if (!(ok)) { printf("FAIL %s\n", name); failures++; } else printf("ok    %s\n", name); } while (0)

static void brain(void) {
    NSArray *providers = @[@"openai", @"anthropic"];
    CHECK(!SGDJResolveBrain(nil, providers, NO), "automatic stays local without a device model");
    CHECK([SGDJResolveBrain(nil, providers, YES) isEqual:@"apple"], "automatic never opts in to a cloud provider");
    NSString *prompt = SGEchoPrompt(@[@"rain", @"remove Red"]);
    NSString *lines = @"{\"lines\":[\"Night\",\"A|One\",\"B|Two\",\"C|Three\"]}";
    for (NSString *tag in providers) {
        BOOL claude = [tag isEqual:@"anthropic"];
        CHECK([SGDJResolveBrain(tag, providers, YES) isEqual:tag], "an explicitly chosen cloud brain takes priority");
        NSString *problem = nil;
        NSURLRequest *request = claude ? SGClaudeRequest(@"playlist", prompt, &problem) : SGOpenAIRequest(@"playlist", prompt, SGLyricsReplyList, &problem);
        NSDictionary *body = [NSJSONSerialization JSONObjectWithData:request.HTTPBody options:0 error:nil];
        NSString *text = [body[@"messages"] lastObject][@"content"];
        CHECK(([request.URL.host isEqual:claude ? @"api.anthropic.com" : @"api.openai.com"] && [text hasSuffix:@"rain\nremove Red"]),
              "playlist requests carry revisions to the selected service in order");
        NSArray *answer = claude ?
            SGClaudeReplyIn(@{@"content":@[@{@"type":@"text", @"text":lines}], @"stop_reason":@"end_turn"}, 200, nil, SGEchoListCount, SGLyricsReplyList, &problem) :
            SGOpenAIReplyIn(@{@"choices":@[@{@"message":@{@"content":lines}, @"finish_reason":@"stop"}]}, SGEchoListCount, SGLyricsReplyList);
        SGEchoRevision *draft = [SGEchoRevision draft:answer request:@"rain" previous:nil];
        CHECK([draft.shareText isEqual:@"Night\nA — One\nB — Two\nC — Three"], "wire answer becomes a title and plain-text songs");
    }
}

static void drafts(void) {
    NSArray *invalid = @[@"Rain", @"A|One", @"B|Two", @"a|one", @"X|spotify:track:untrusted"];
    CHECK(![SGEchoRevision draft:invalid request:@"rain" previous:nil], "a model cannot fill a draft with duplicates or Spotify addresses");
    SGPlay *a = [SGPlay new], *b = [SGPlay new];
    a.artist = @"Sky"; a.title = @"Mist"; a.album = @""; a.uri = @"spotify:track:aaaaaaaaaaaaaaaaaaaaaa";
    b.artist = @"Air"; b.title = @"Cloud"; b.album = @""; b.uri = @"spotify:track:bbbbbbbbbbbbbbbbbbbbbb";
    NSArray *history = @[a, b, a];
    SGEchoRevision *one = [SGEchoRevision history:history excluding:nil request:@"Air" previous:nil];
    CHECK([one.uris.firstObject isEqual:@"spotify:track:bbbbbbbbbbbbbbbbbbbbbb"], "an artist request outranks more frequent history");
    one.name = @"Rain";
    [one.selected removeIndex:1];
    SGEchoRevision *two = [SGEchoRevision history:history excluding:nil request:@"without Air" previous:one];
    CHECK(([two.songs isEqual:@[@[@"Sky", @"Mist"]]] && !two.shareText), "history revisions remove artists and carry unchecked songs to new positions");
    [two.selected addIndex:0];
    CHECK([two.shareText isEqual:@"Rain\nSky — Mist"], "edited title and checked tracks form the share text");
    CHECK([two.previous.shareText isEqual:@"Rain\nAir — Cloud"], "undo restores an independent checklist");
    NSDictionary *wrong = @{@"id":@"aaaaaaaaaaaaaaaaaaaaaa", @"name":@"Cloud", @"artists":@[@{@"name":@"Sky"}]};
    NSDictionary *hit = @{@"id":@"bbbbbbbbbbbbbbbbbbbbbb", @"name":@"Cloud", @"artists":@[@{@"name":@"Áir"}]};
    NSString *match = SGEchoMatchedURI(@{@"tracks":@{@"items":@[wrong, hit]}}, @[@"Air", @"Cloud"]);
    CHECK([match isEqual:@"spotify:track:bbbbbbbbbbbbbbbbbbbbbb"], "Spotify matching needs both the title and artist");
}

static void archive(void) {
    NSURL *folder = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString]];
    NSFileManager *fm = NSFileManager.defaultManager;
    [fm createDirectoryAtURL:folder withIntermediateDirectories:NO attributes:nil error:nil];
    NSUUID *identity = [[NSUUID alloc] initWithUUIDString:@"ABCDEFAB-1234-5678-9012-ABCDEFABCDEF"];
    CHECK([SGDJTasteFileName(identity) isEqual:@"Retrine DJ ABCDEFAB-1234-5678-9012-ABCDEFABCDEF.json"], "taste backup file names retain the full identity");
    NSURL *file = [folder URLByAppendingPathComponent:SGDJTasteFileName(identity)];
    SGDJNote *note = [SGDJNote new];
    note.at = 1234; note.what = SGDJNoteLiked; note.song = @"spotify:track:aaaaaaaaaaaaaaaaaaaaaa";
    NSDictionary *memory = @{@"account":@"listener", @"told":@{@"kind:1":@{@"name":@"Known",@"at":@1234,@"word":@1}},
                             @"forgot":@{}, @"notes":@[note.line]};
    BOOL (^current)(void) = ^BOOL { return YES; };
    CHECK(SGDJTasteFileWrite(folder, identity, memory, YES, current) && [SGDJTasteFileRead(file, @"listener") isEqual:memory], "DJ taste records and feedback survive Files round trip");
    CHECK(!SGDJTasteFileRead(file, @"other"), "another account cannot import the backup");
    CHECK(!SGDJTasteFileWrite(folder, identity, memory, YES, current), "creating a backup never replaces an existing file");
    CHECK(!SGDJTasteFileWrite(folder, identity, memory, NO, ^BOOL { return NO; }), "stopped backup does not commit a pending write");
    [fm removeItemAtURL:folder error:nil];
}

int DJHybridChecks(void) {
    brain();
    drafts();
    archive();
    return failures;
}
