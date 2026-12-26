#import "SGDJEleven.h"
#import "SGDJTransport.h"
#import "SGDJShow.h"
#import "Core/SGCore.h"
#import "Core/SGKeychain.h"
#import "Core/SGDataRoot.h"
#import <CommonCrypto/CommonDigest.h>
#import <AVFoundation/AVFoundation.h>

static NSString *const service = @"app.retrine.dj.elevenlabs";
static NSString *const model = @"eleven_multilingual_v2";
static NSUInteger generation;
static NSURLSession *session;
static NSInteger reserved;
static const NSUInteger cacheSize = 500;

BOOL SGDJElevenHasKey(void) { return SGKeychainRead(service, @"tts").length > 0; }

static void resetAccount(void) {
    generation++;
    reserved = 0;
    [session invalidateAndCancel];
    session = nil;
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyVitrineDJCredits];
    [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyVitrineDJElevenVoice];
}

BOOL SGDJElevenStore(NSString *value) {
    if (!value.length || [value rangeOfCharacterFromSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length ||
        [value rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].length ||
        SGKeychainStore(service, @"tts", value) != errSecSuccess) return NO;
    resetAccount();
    return YES;
}

BOOL SGDJElevenForget(void) {
    if (!SGKeychainForget(service)) return NO;
    resetAccount();
    return YES;
}

static void request(NSString *path, NSDictionary *body, void (^done)(NSData *, NSHTTPURLResponse *)) {
    NSString *key = SGKeychainRead(service, @"tts");
    if (!key.length) { done(nil, nil); return; }
    if (!session) session = [SGDJTransport session];
    NSURL *url = [NSURL URLWithString:[@"https://api.elevenlabs.io" stringByAppendingString:path]];
    NSMutableURLRequest *http = [NSMutableURLRequest requestWithURL:url];
    [http setValue:key forHTTPHeaderField:@"xi-api-key"];
    if (body) {
        http.HTTPMethod = @"POST";
        http.timeoutInterval = 10; // Same deadline as rewording a set.
        [http setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
        http.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
    }
    NSUInteger ticket = generation;
    [[session dataTaskWithRequest:http completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSHTTPURLResponse *reply = (NSHTTPURLResponse *)response;
        dispatch_async(dispatch_get_main_queue(), ^{
            BOOL current = generation == ticket;
            done(current && !error && reply.statusCode == 200 ? data : nil, current ? reply : nil);
        });
    }] resume];
}

static NSDictionary *json(NSData *data) {
    id value = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
    return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSInteger daysLeft(NSDictionary *credits) {
    NSTimeInterval remaining = [credits[@"reset"] timeIntervalSinceNow];
    return remaining > 0 ? (NSInteger)ceil(remaining / 86400.) : 0;
}

static NSMutableDictionary *balance(void) {
    NSMutableDictionary *credits = [[NSUserDefaults.standardUserDefaults dictionaryForKey:SGKeyVitrineDJCredits] mutableCopy];
    if (!daysLeft(credits)) return nil;
    if (![NSCalendar.currentCalendar isDateInToday:credits[@"day"]]) {
        credits[@"day"] = NSDate.date;
        credits[@"today"] = @0;
    }
    return credits;
}

static NSInteger limit(NSDictionary *credits) {
    NSInteger daily = [NSUserDefaults.standardUserDefaults integerForKey:SGKeyVitrineDJDailyLimit];
    NSInteger left = [credits[@"left"] integerValue], used = [credits[@"today"] integerValue];
    NSInteger days = daysLeft(credits);
    if (!days) return 0;
    return daily > 0 ? daily : (left + used) / days;
}

NSString *SGDJElevenCredits(void) {
    NSDictionary *credits = balance();
    if (!credits) return SGL(@"settings.dj.retrine.credits_missing", @"Refresh credits before using ElevenLabs.");
    NSInteger used = [credits[@"today"] integerValue], left = [credits[@"left"] integerValue];
    return [NSString stringWithFormat:SGL(@"settings.dj.retrine.credits", @"Today: %ld of %ld credits • %ld left • At this pace: %ld left at renewal"),
        (long)used, (long)limit(credits), (long)left, (long)MAX(0, left - used * (daysLeft(credits) - 1))];
}

static void refresh(void (^done)(BOOL)) {
    NSUInteger ticket = generation;
    request(@"/v1/user/subscription", nil, ^(NSData *data, NSHTTPURLResponse *response) {
        NSDictionary *info = json(data);
        NSNumber *used = info[@"character_count"], *total = info[@"character_limit"], *reset = info[@"next_character_count_reset_unix"];
        if (ticket != generation || ![used isKindOfClass:NSNumber.class] || ![total isKindOfClass:NSNumber.class] ||
            ![reset isKindOfClass:NSNumber.class] || reset.doubleValue <= NSDate.date.timeIntervalSince1970) { done(NO); return; }
        NSDictionary *old = balance();
        NSInteger available = MAX(0, total.integerValue - used.integerValue);
        [NSUserDefaults.standardUserDefaults setObject:@{@"left":@(available), @"today":old[@"today"] ?: @0, @"day":NSDate.date,
            @"reset":[NSDate dateWithTimeIntervalSince1970:reset.doubleValue]} forKey:SGKeyVitrineDJCredits];
        done(YES);
    });
}

static BOOL voiceID(NSString *identifier) {
    return [identifier isKindOfClass:NSString.class] && identifier.length &&
        [identifier rangeOfCharacterFromSet:NSCharacterSet.alphanumericCharacterSet.invertedSet].location == NSNotFound;
}

void SGDJElevenLoad(void (^done)(NSArray<NSDictionary *> *)) {
    refresh(^(BOOL valid) {
        if (!valid) { done(nil); return; }
        request(@"/v2/voices?page_size=100", nil, ^(NSData *data, NSHTTPURLResponse *response) {
            NSArray *list = json(data)[@"voices"];
            if (![list isKindOfClass:NSArray.class]) { done(nil); return; }
            NSMutableArray *voices = [NSMutableArray array];
            for (NSDictionary *voice in list)
                if ([voice isKindOfClass:NSDictionary.class] && voiceID(voice[@"voice_id"]) && [voice[@"name"] isKindOfClass:NSString.class])
                    [voices addObject:voice];
            done(voices);
        });
    });
}

static dispatch_queue_t clips(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ queue = dispatch_queue_create("retrine.dj.clips", DISPATCH_QUEUE_SERIAL); });
    return queue;
}

static NSURL *location(NSString *voice, NSString *text) {
    NSData *data = [[@[model, voice, text] componentsJoinedByString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
    unsigned char hash[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, hash);
    NSMutableString *name = [NSMutableString string];
    for (NSUInteger i = 0; i < sizeof hash; i++) [name appendFormat:@"%02x", hash[i]];
    NSURL *folder = [SGDataRoot(NSCachesDirectory) URLByAppendingPathComponent:@"DJClips" isDirectory:YES];
    return [[folder URLByAppendingPathComponent:name] URLByAppendingPathExtension:@"mp3"];
}

static SGDJClip *decode(NSURL *file) {
    if (!file || ![NSFileManager.defaultManager fileExistsAtPath:file.path]) return nil;
    AVAudioFile *mp3 = [[AVAudioFile alloc] initForReading:file error:nil];
    if (mp3.length <= 0 || mp3.length > UINT32_MAX) return nil;
    AVAudioPCMBuffer *pcm = [[AVAudioPCMBuffer alloc] initWithPCMFormat:mp3.processingFormat frameCapacity:(AVAudioFrameCount)mp3.length];
    if (!pcm || ![mp3 readIntoBuffer:pcm error:nil] || !pcm.floatChannelData || !pcm.frameLength) return nil;
    return [SGDJClip clip:[NSData dataWithBytes:pcm.floatChannelData[0] length:pcm.frameLength * sizeof(float)] rate:pcm.format.sampleRate];
}

static SGDJClip *store(NSURL *file, NSData *data) {
    NSURL *folder = file.URLByDeletingLastPathComponent;
    NSFileManager *fm = NSFileManager.defaultManager;
    if (![fm createDirectoryAtURL:folder withIntermediateDirectories:YES attributes:nil error:nil] ||
        ![data writeToURL:file options:NSDataWritingAtomic error:nil]) return nil;
    SGDJClip *clip = decode(file);
    if (!clip) { [fm removeItemAtURL:file error:nil]; return nil; }
    NSArray *files = [fm contentsOfDirectoryAtURL:folder includingPropertiesForKeys:@[NSURLContentModificationDateKey] options:NSDirectoryEnumerationSkipsHiddenFiles error:nil];
    if (files.count > cacheSize) {
        NSArray *sorted = [files sortedArrayUsingComparator:^NSComparisonResult(NSURL *a, NSURL *b) {
            NSDate *first, *second;
            [a getResourceValue:&first forKey:NSURLContentModificationDateKey error:nil];
            [b getResourceValue:&second forKey:NSURLContentModificationDateKey error:nil];
            return first && second ? [first compare:second] : NSOrderedSame;
        }];
        for (NSUInteger i = 0; i < sorted.count - cacheSize; i++) [fm removeItemAtURL:sorted[i] error:nil];
    }
    return clip;
}

void SGDJElevenSpeak(NSString *text, NSString *voice, void (^done)(SGDJClip *)) {
    if (!voiceID(voice) || !text.length || !SGDJElevenHasKey()) { done(nil); return; }
    NSUInteger ticket = generation;
    dispatch_async(clips(), ^{
        NSURL *file = location(voice, text);
        SGDJClip *cached = decode(file);
        dispatch_async(dispatch_get_main_queue(), ^{
            if (ticket != generation || !file) { done(nil); return; }
            if (cached) { done(cached); return; }
            void (^synthesize)(BOOL) = ^(BOOL valid) {
                NSDictionary *credits = balance();
                NSInteger cost = (NSInteger)text.length;
                if (!valid || ticket != generation || !credits || cost + reserved > [credits[@"left"] integerValue] ||
                    cost + reserved + [credits[@"today"] integerValue] > limit(credits)) { done(nil); return; }
                reserved += cost;
                NSString *path = [NSString stringWithFormat:@"/v1/text-to-speech/%@?output_format=mp3_44100_128", voice];
                request(path, @{@"text":text, @"model_id":model}, ^(NSData *data, NSHTTPURLResponse *response) {
                    if (ticket != generation) { done(nil); return; }
                    reserved -= cost;
                    NSMutableDictionary *now = balance();
                    if (!data.length) { done(nil); return; }
                    NSInteger actual = [[response valueForHTTPHeaderField:@"character-cost"] integerValue];
                    NSInteger charge = actual > 0 ? actual : cost;
                    now[@"today"] = @([now[@"today"] integerValue] + charge);
                    now[@"left"] = @(MAX(0, [now[@"left"] integerValue] - charge));
                    if (now) [NSUserDefaults.standardUserDefaults setObject:now forKey:SGKeyVitrineDJCredits];
                    dispatch_async(clips(), ^{
                        SGDJClip *clip = store(file, data);
                        dispatch_async(dispatch_get_main_queue(), ^{ done(ticket == generation ? clip : nil); });
                    });
                });
            };
            if (balance()) synthesize(YES);
            else refresh(synthesize);
        });
    });
}
