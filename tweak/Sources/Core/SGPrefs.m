#import "SGPrefs.h"
#import <os/lock.h>
#import <stdatomic.h>

// Hooks read switches on every layout and frame, and a defaults read takes CFPreferences' lock: each key's
// stored value (NSNull for none) is kept after its first read and all are dropped whenever the defaults
// change, so a write still applies to the next read.
static os_unfair_lock memoLock = OS_UNFAIR_LOCK_INIT;
static NSMutableDictionary<NSString *, id> *memo;
static NSUInteger memoGeneration;
static atomic_bool restartPending;

NSSet<NSString *> *SGPrivatePreferenceKeys(void) {
    static NSSet<NSString *> *keys;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        keys = [NSSet setWithArray:@[SGKeyDriverToken, SGKeyDriverTokenRotated, SGKeyDriverTokenLegacyRotation,
                                    SGKeyVitrineDJMemory, SGKeyVitrineDJQueues, SGKeyVitrineDJTasteFiles, SGKeyVitrineDJCredits, @"spotifyglass.vitrineDJ.name",
                                    SGKeyLyricsOutputDelays, @"spotifyglass.albumPlaces", @"spotifyglass.episodePause",
                                    @"spotifyglass.sleepTimer.repeatHeld", @"spotifyglass.stats.others.asked",
                                    SGKeySponsorBlockUserIDServer, SGKeySponsorBlockDrafts, @"spotifyglass.sponsorblock.userID",
                                    @"spotifyglass.musixmatch.token", @"spotifyglass.motion.token",
                                    @"spotifyglass.redesign.lyrics.lineCorrections"]];
    });
    return keys;
}

BOOL SGPrivatePreferenceKey(NSString *key) {
    return [SGPrivatePreferenceKeys() containsObject:key];
}

static NSUInteger keptIndex(NSArray *list, NSString *identifier) {
    return [list indexOfObjectPassingTest:^BOOL(id entry, NSUInteger index, BOOL *stop) {
        return [entry isKindOfClass:NSDictionary.class] && [entry[@"id"] isEqual:identifier];
    }];
}

NSDictionary *SGKeptFor(NSString *key, NSString *identifier) {
    NSArray *list = [NSUserDefaults.standardUserDefaults arrayForKey:key];
    NSUInteger index = keptIndex(list, identifier);
    return index < list.count ? list[index] : nil;
}

void SGKeepFor(NSString *key, NSString *identifier, NSDictionary *entry, NSUInteger limit) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSMutableArray *list = [NSMutableArray arrayWithArray:[defaults arrayForKey:key]];
    NSUInteger index = keptIndex(list, identifier);
    if (index != NSNotFound) [list removeObjectAtIndex:index];
    if (entry) {
        NSMutableDictionary *named = [entry mutableCopy];
        named[@"id"] = identifier;
        [list addObject:named];
        if (list.count > limit) [list removeObjectsInRange:NSMakeRange(0, list.count - limit)];
    }
    [defaults setObject:list forKey:key];
}

void SGPrefsChanged(void) {
    os_unfair_lock_lock(&memoLock);
    [memo removeAllObjects];
    memoGeneration++;
    os_unfair_lock_unlock(&memoLock);
}

static void ensureMemo(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        memo = [NSMutableDictionary dictionary];
        // Posted on the writing thread, which a main-queue observer would leave waiting on main.
        [NSNotificationCenter.defaultCenter addObserverForName:NSUserDefaultsDidChangeNotification object:nil queue:nil
                                                    usingBlock:^(NSNotification *note) { SGPrefsChanged(); }];
    });
}

static id readScalar(NSString *key) {
    id value = [NSUserDefaults.standardUserDefaults objectForKey:key];
    // These readers accept numeric values and numeric strings. Other property-list values
    // from an import or hand edit are unset, including the stock marker.
    if (![value isKindOfClass:NSNumber.class] && ![value isKindOfClass:NSString.class]) value = nil;
    return value;
}

static void publishScalar(NSString *key, id value, NSUInteger generation) {
    os_unfair_lock_lock(&memoLock);
    // A write during the read dropped the memo, and the value read may predate it.
    if (generation == memoGeneration) memo[key] = value ?: NSNull.null;
    os_unfair_lock_unlock(&memoLock);
}

static id stored(NSString *key) {
    ensureMemo();
    os_unfair_lock_lock(&memoLock);
    id value = memo[key];
    NSUInteger generation = memoGeneration;
    os_unfair_lock_unlock(&memoLock);
    if (value) return value == NSNull.null ? nil : value;
    value = readScalar(key);
    publishScalar(key, value, generation);
    return value;
}

BOOL SGFlag(NSString *key, BOOL fallback) {
    ensureMemo();
    os_unfair_lock_lock(&memoLock);
    id value = memo[key];
    id stock = (value == NSNull.null && fallback) ? memo[SGKeyStock] : nil;
    NSUInteger generation = memoGeneration;
    os_unfair_lock_unlock(&memoLock);

    if (value) {
        if (value != NSNull.null) return [value boolValue];
        if (!fallback) return NO;
        if (stock) return stock == NSNull.null ? YES : ![stock boolValue];
        stock = readScalar(SGKeyStock);
        publishScalar(SGKeyStock, stock, generation);
        return ![stock boolValue];
    }

    value = readScalar(key);
    if (value || !fallback) {
        publishScalar(key, value, generation);
        return value ? [value boolValue] : NO;
    }

    os_unfair_lock_lock(&memoLock);
    if (generation == memoGeneration) memo[key] = NSNull.null;
    stock = memo[SGKeyStock];
    generation = memoGeneration;
    os_unfair_lock_unlock(&memoLock);
    if (stock) return stock == NSNull.null ? YES : ![stock boolValue];

    stock = readScalar(SGKeyStock);
    publishScalar(SGKeyStock, stock, generation);
    return ![stock boolValue];
}

BOOL SGEnabled(NSString *key) {
    return SGFlag(key, YES);
}

BOOL SGHidden(NSString *key) {
    return SGFlag(key, NO);
}

void SGSetEnabled(NSString *key, BOOL on) {
    [NSUserDefaults.standardUserDefaults setBool:on forKey:key];
    SGPrefsChanged();
}

NSInteger SGInt(NSString *key, NSInteger fallback) {
    id value = stored(key);
    return value ? [value integerValue] : fallback;
}

void SGSetInt(NSString *key, NSInteger value) {
    [NSUserDefaults.standardUserDefaults setInteger:value forKey:key];
    SGPrefsChanged();
}

NSString *const SGFlagOverridePrefix = @"spotifyglass.flag.";

id SGFlagOverride(NSString *key) {
    return readScalar([SGFlagOverridePrefix stringByAppendingString:key]);
}

void (^SGRestartMayHaveChanged)(void);
static NSMutableDictionary<NSString *, BOOL (^)(void)> *sg_differs;   // from the value at launch

void SGRestartWillChange(NSString *setting, id (^value)(void)) {
    // After the write this call comes before.
    dispatch_async(dispatch_get_main_queue(), ^{ if (SGRestartMayHaveChanged) SGRestartMayHaveChanged(); });
    if (sg_differs[setting]) return;
    if (!sg_differs) sg_differs = [NSMutableDictionary dictionary];
    id launch = value() ?: NSNull.null;
    sg_differs[setting] = ^BOOL { return ![launch isEqual:value() ?: NSNull.null]; };
}

NSUInteger SGRestartCount(void) {
    NSUInteger count = 0;
    for (NSString *setting in sg_differs) count += sg_differs[setting]();
    return count;
}

static NSMutableDictionary<NSString *, id (^)(void)> *flagRestartValues;

void SGRegisterFlagRestartValue(NSString *key, id (^read)(void)) {
    if (!flagRestartValues) flagRestartValues = [NSMutableDictionary dictionary];
    flagRestartValues[key] = [read copy];
}

void SGSetFlagOverride(NSString *flag, id value) {
    NSString *key = [SGFlagOverridePrefix stringByAppendingString:flag];
    SGRestartWillChange(key, flagRestartValues[flag] ?: ^id { return SGFlagOverride(flag); });
    if (value) [NSUserDefaults.standardUserDefaults setObject:value forKey:key];
    else [NSUserDefaults.standardUserDefaults removeObjectForKey:key];
}

void SGMigrateKey(NSString *from, NSString *to) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    id value = [store objectForKey:from];
    if (!value || [store objectForKey:to]) return;
    [store setObject:value forKey:to];
    [store removeObjectForKey:from];
}

BOOL SGRestartPending(void) {
    return atomic_load(&restartPending);
}

NSNotificationName const SGWillRestartNotification = @"spotifyglass.willRestart";

void SGRestartPrepareExit(void) {
    [NSNotificationCenter.defaultCenter postNotificationName:SGWillRestartNotification object:nil];
}

void SGRestartSpotify(void) {
    SGRestartSpotifyAfter(nil);
}

void SGRestartSpotifyAfter(void (^last)(void)) {
    atomic_store(&restartPending, YES);
    [NSUserDefaults.standardUserDefaults synchronize];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGRestartPrepareExit();
        if (last) last();
        [NSUserDefaults.standardUserDefaults synchronize];
        exit(0);
    });
}
