#import <AVFoundation/AVFoundation.h>
#import <stdatomic.h>
#import "Core/SGCore.h"
#import "Core/SGDataRoot.h"
#import "Shared/Account/SGAccountScope.h"
#import "SGDJLearning.h"
#import "SGDJMemory.h"
#import "SGDJRequest.h"

static BOOL sBegun;
static SGAccountScope *sScope;
static BOOL sCheckedRequest;
static SGDJNotebook *sHistory;
static SGDJTaste *sTaste;
static NSMutableArray<SGDJNote *> *sSince;               // written down while the file is read, nil when it is not
static NSUInteger sReads;                                // only the last one started counts
static NSMutableArray<dispatch_block_t> *sReady;
static NSString *sOutput;
NSNotificationName const SGDJLearningChanged = @"SGDJLearningChanged";

static void changed(void) {
    [NSNotificationCenter.defaultCenter postNotificationName:SGDJLearningChanged object:nil];
}

NSString *SGDJOutput(void) { return sOutput; }
SGDJTaste *SGDJTasteNow(void) { return sScope == SGAccountScope.current ? sTaste : nil; }

// A like and the unlike after it are learned in order, however long their metadata takes.
static atomic_uint_fast64_t sGeneration;
static NSMutableArray<dispatch_block_t> *sSaves;

uint64_t SGDJLearningGeneration(void) { return atomic_load(&sGeneration); }
BOOL SGDJLearningCurrent(uint64_t generation) {
    return sScope && generation == SGDJLearningGeneration() && sScope == SGAccountScope.current;
}
static void retireSaves(void) {
    atomic_fetch_add(&sGeneration, 1);
    sSaves = nil;
}

void SGDJLearnInTurn(uint64_t generation, void (^prepare)(SGDJCommitSave commit)) {
    if (!sHistory || !SGDJLearningCurrent(generation)) return;
    if (!sSaves) sSaves = [NSMutableArray array];
    [sSaves addObject:^{
        __block BOOL finished = NO;
        prepare(^(dispatch_block_t changes) {
            if (finished || !SGDJLearningCurrent(generation)) return;
            finished = YES;
            changes();
            if (!SGDJLearningCurrent(generation)) return;
            [sSaves removeObjectAtIndex:0];
            if (sSaves.count) sSaves[0]();
        });
    }];
    if (sSaves.count == 1) sSaves[0]();
}

#pragma mark - The account's own

NSDictionary<NSString *, id> *SGDJOwn(void) {
    return (sScope && sScope == SGAccountScope.current ? SGDJStored()[@"accounts"][sScope.key] : nil) ?: @{};
}
void SGDJKeepOwn(NSDictionary<NSString *, id> *changes) {
    if (!sScope || sScope != SGAccountScope.current) return;
    NSMutableDictionary *memory = [SGDJStored() mutableCopy];
    NSMutableDictionary *accounts = [NSMutableDictionary dictionaryWithDictionary:memory[@"accounts"]];
    NSMutableDictionary *own = [NSMutableDictionary dictionaryWithDictionary:accounts[sScope.key]];
    [own addEntriesFromDictionary:changes];
    [own removeObjectsForKeys:[changes allKeysForObject:NSNull.null]];
    accounts[sScope.key] = own;
    memory[@"accounts"] = accounts;
    SGDJStore(memory, changes[@"told"] || changes[@"forgot"] || changes[@"taps"] || changes[@"holiday"]);
    if (changes[@"told"] || changes[@"forgot"]) changed();
}
NSDictionary<NSString *, NSDictionary *> *SGDJTold(void) { return SGDJOwn()[@"told"] ?: @{}; }

NSDictionary *SGDJRequestToResume(double now) {
    if (!sScope || sScope != SGAccountScope.current || sCheckedRequest) return nil;
    sCheckedRequest = YES;
    NSDictionary *request = SGDJOwn()[@"request"];
    return SGDJRequestStands(request, sScope.key, now) ? request : nil;
}

// Legacy sets and requests carry their own account. Do not attribute a mixed history to whoever signs in next.
static void adopt(void) {
    NSDictionary *stored = SGDJStored();
    NSMutableDictionary *memory = [stored mutableCopy];
    NSMutableDictionary *accounts = [NSMutableDictionary dictionaryWithDictionary:memory[@"accounts"]];
    NSMutableSet *owners = [NSMutableSet setWithArray:accounts.allKeys];
    NSDictionary *request = memory[@"request"];
    if (request[@"account"]) [owners addObject:request[@"account"]];
    for (NSDictionary *set in memory[@"sets"]) if (set[@"account"]) [owners addObject:set[@"account"]];
    NSString *owner = owners.count > 1 ? nil : owners.anyObject ?: sScope.key;
    NSMutableDictionary<NSString *, NSMutableDictionary *> *old = [NSMutableDictionary dictionary];
    for (NSString *key in @[@"taste", @"taps", @"recent", @"said", @"nights", @"moods", @"request"]) {
        NSString *account = [key isEqual:@"request"] ? request[@"account"] : owner;
        if (!account || !memory[key]) continue;
        if (!old[account]) old[account] = [NSMutableDictionary dictionary];
        old[account][key] = memory[key];
        [memory removeObjectForKey:key];
    }
    NSMutableArray *unassigned = [NSMutableArray array];
    for (NSDictionary *set in memory[@"sets"]) {
        NSString *account = set[@"account"] ?: owner;
        if (!account) { [unassigned addObject:set]; continue; }
        if (!old[account]) old[account] = [NSMutableDictionary dictionary];
        if (!old[account][@"sets"]) old[account][@"sets"] = [NSMutableArray array];
        NSMutableDictionary *ownedSet = [set mutableCopy];
        ownedSet[@"account"] = account;
        [old[account][@"sets"] addObject:ownedSet];
    }
    if (!old.count) return;
    memory[@"sets"] = unassigned.count ? unassigned : nil;
    for (NSString *account in old) {
        [old[account] addEntriesFromDictionary:accounts[account] ?: @{}];
        accounts[account] = old[account];
    }
    memory[@"accounts"] = accounts;
    SGDJStore(memory, NO);
}

#pragma mark - The history

static SGDJTaste *made(NSDictionary *own, NSArray<SGDJNote *> *notes) {
    SGDJTaste *taste = [[SGDJTaste alloc] initWithTold:own[@"told"] forgot:own[@"forgot"]];
    for (SGDJNote *note in notes) [taste take:note];
    return taste;
}

static void readOutput(void) {
    NSString *output = AVAudioSession.sharedInstance.currentRoute.outputs.firstObject.portType;
    dispatch_async(dispatch_get_main_queue(), ^{ sOutput = output; });
}

static void readHistory(void) {
    SGDJTaste *before = sTaste;
    NSUInteger number = ++sReads;
    sSince = [NSMutableArray array];
    NSDictionary *own = SGDJOwn();
    [sHistory read:^id(NSArray<SGDJNote *> *notes) {
        SGLog(@"vitrine dj: learned from %lu lines", (unsigned long)notes.count);
        return made(own, notes);
    } then:^(SGDJTaste *taste) {
        if (number != sReads || sScope != SGAccountScope.current) return;
        if (sTaste == before) sTaste = taste;   // else all of it was forgotten meanwhile
        sTaste.told = SGDJTold();               // the listener can have told it more meanwhile
        for (SGDJNote *note in sSince) [sTaste take:note];
        sSince = nil;
        NSArray<dispatch_block_t> *waiting = sReady;
        sReady = nil;
        SGAccountScope *scope = sScope;
        for (dispatch_block_t one in waiting) {
            if (scope != SGAccountScope.current) break;
            one();
        }
    }];
}

void SGDJLearningTurns(void) {
    SGAccountScope *scope = SGAccountScope.current;
    if (!sBegun || scope == sScope) return;
    retireSaves();
    sReady = nil;
    sCheckedRequest = NO;
    sScope = scope;
    sHistory = nil;   // what it was still told to write is written
    sTaste = nil;
    sSince = nil;
    sReads++;
    if (!scope) return;
    adopt();
    NSString *folder = SGDataRoot(NSApplicationSupportDirectory).path;
    if (!folder) return;
    sHistory = [[SGDJNotebook alloc] initWithPath:[folder stringByAppendingPathComponent:[NSString stringWithFormat:@"DJ-%@.tsv", scope.key]]];
    readHistory();
}

void SGDJLearningBegin(void (^ready)(void)) {
    if (!sBegun) {
        sBegun = YES;
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{ readOutput(); });
        // On the thread that posts it, which is not the main one.
        [NSNotificationCenter.defaultCenter addObserverForName:AVAudioSessionRouteChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) { readOutput(); }];
    }
    SGDJLearningTurns();
    if (!ready || !sHistory) return;
    if (!sSince) ready();
    else [sReady = sReady ?: [NSMutableArray array] addObject:ready];
}

BOOL SGDJLearnsNow(void) {
    NSTimeZone *zone = NSTimeZone.localTimeZone;
    return sHistory && sScope == SGAccountScope.current && SGEnabled(SGKeyVitrineDJLearns) && !SGDJNightEnds(SGDJNightsAt(SGDJOwn()[@"nights"], NSDate.date.timeIntervalSince1970, zone, NO), zone);
}

void SGDJLearn(SGDJNote *note) {
    if (!SGEnabled(SGKeyVitrineDJLearns) || !sHistory || sScope != SGAccountScope.current) return;
    [sHistory add:note];
    if (sSince) [sSince addObject:note];
    else [sTaste take:note];
    changed();
}

void SGDJTell(NSString *subject, NSString *name, SGDJWord word) {
    if (!sScope || sScope != SGAccountScope.current) return;
    NSDictionary *told = SGDJToldAlso(SGDJTold(), subject, name, word, NSDate.date.timeIntervalSince1970);
    sTaste.told = told;
    SGDJKeepOwn(@{@"told": told});
}

SGDJArtistReply SGDJArtistFeedback(SGDJWord word, void (^done)(BOOL answered, SGDJFound *artist)) {
    uint64_t generation = SGDJLearningGeneration();
    return ^(NSData *answer) {
        if (!SGDJLearningCurrent(generation)) return;
        for (SGDJFound *artist in SGDJFoundIn(answer)) {
            if (![artist.uri hasPrefix:@"spotify:artist:"] || !artist.name.length) continue;
            SGDJTell(artist.uri, artist.name, word);
            done(YES, artist);
            return;
        }
        done(answer != nil, nil);
    };
}

void SGDJForget(NSString *subject) {
    if (!sScope || sScope != SGAccountScope.current) return;
    double now = NSDate.date.timeIntervalSince1970;
    NSMutableDictionary *forgot = [NSMutableDictionary dictionaryWithDictionary:SGDJOwn()[@"forgot"]];
    forgot[subject] = @(now);
    SGDJKeepOwn(@{@"forgot": forgot});
    [sTaste forget:subject at:now];
    SGDJTell(subject, nil, SGDJWordNone);
    if (sSince) readHistory();   // the scores that are being made do not know of it
}

// What a song taught cannot be taken off the scores, on which each later one rests. They are made again without it.
void SGDJTakeBack(NSString *song, void (^done)(void)) {
    if (!sHistory || sScope != SGAccountScope.current) return;
    [sHistory takeBack:song];
    changed();
    if (done) [sReady = sReady ?: [NSMutableArray array] addObject:done];
    readHistory();
}

// The account's own, and no other's. The songs played lately stay known, or they would all come again.
void SGDJForgetAll(void) {
    if (!sScope || sScope != SGAccountScope.current) return;
    retireSaves();
    [sHistory erase];
    sTaste = [[SGDJTaste alloc] initWithTold:nil forgot:nil];
    if (sSince) sSince = [NSMutableArray array];
    SGDJKeepOwn(@{@"told": NSNull.null, @"forgot": NSNull.null, @"taste": NSNull.null, @"taps": NSNull.null, @"holiday": NSNull.null, @"request": NSNull.null});
}

void SGDJLearningFlush(void) { [SGDJNotebook flush]; }

void SGDJLearningSnapshot(void (^done)(NSDictionary *)) {
    uint64_t generation = SGDJLearningGeneration();
    if (!sHistory || !SGDJLearningCurrent(generation)) { done(nil); return; }
    NSDictionary *own = SGDJOwn();
    NSString *account = sScope.key;
    [sHistory read:^id(NSArray<SGDJNote *> *notes) {
        return @{@"account":account, @"notes":[notes valueForKey:@"line"], @"told":own[@"told"] ?: @{}, @"forgot":own[@"forgot"] ?: @{}};
    } then:^(NSDictionary *memory) {
        done(SGDJLearningCurrent(generation) ? memory : nil);
    }];
}

void SGDJLearningMerge(NSDictionary *memory, void (^done)(BOOL)) {
    uint64_t generation = SGDJLearningGeneration();
    if (!sHistory || !SGDJLearningCurrent(generation) || ![memory[@"account"] isEqual:sScope.key]) { done(NO); return; }
    [sHistory merge:memory[@"notes"] done:^(BOOL saved) {
        if (!saved || !SGDJLearningCurrent(generation)) { done(NO); return; }
        NSMutableDictionary *told = [SGDJTold() mutableCopy];
        NSMutableDictionary *forgot = [NSMutableDictionary dictionaryWithDictionary:SGDJOwn()[@"forgot"]];
        for (NSString *key in memory[@"forgot"]) {
            NSNumber *at = memory[@"forgot"][key];
            if (at.doubleValue > [forgot[key] doubleValue]) forgot[key] = at;
            if (at.doubleValue >= [told[key][@"at"] doubleValue]) [told removeObjectForKey:key];
        }
        for (NSString *key in memory[@"told"]) {
            NSDictionary *item = memory[@"told"][key];
            if ([item[@"at"] doubleValue] > MAX([told[key][@"at"] doubleValue], [forgot[key] doubleValue])) told[key] = item;
        }
        SGDJKeepOwn(@{@"told":told, @"forgot":forgot});
        [sReady = sReady ?: [NSMutableArray array] addObject:^{ done(SGDJLearningCurrent(generation)); }];
        readHistory();
    }];
}
