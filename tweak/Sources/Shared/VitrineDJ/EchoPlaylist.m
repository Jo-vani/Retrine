#import "EchoPlaylist.h"
#import "Shared/ListeningStats/SGPlayLog.h"
#include <float.h>

NSString *SGDJResolveBrain(NSString *setting, NSArray<NSString *> *providers, BOOL apple) {
    // Having a translation key does not opt a listener into sharing DJ requests.
    if (setting && [providers containsObject:setting]) return setting;
    return apple ? @"apple" : nil;
}

NSString *SGEchoPrompt(NSArray<NSString *> *requests) {
    return [NSString stringWithFormat:@"Draft a Spotify playlist for the following requests in order. "
        "First string: a short playlist title in the listener's language. Remaining strings: 3 to %d distinct real tracks, "
        "each exactly artist|title. Never include URLs, numbering or explanations.\n%@", SGEchoSongLimit,
        [requests componentsJoinedByString:@"\n"]];
}

static NSString *trim(id value) {
    return [value isKindOfClass:NSString.class] ? [value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] : nil;
}

BOOL SGEchoSpotifyID(NSString *value) {
    return [value isKindOfClass:NSString.class] && value.length == 22 &&
        [value rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:
            @"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"].invertedSet].location == NSNotFound;
}

static NSString *phrase(NSString *value) {
    NSString *folded = [trim(value).lowercaseString stringByFoldingWithOptions:NSDiacriticInsensitiveSearch | NSWidthInsensitiveSearch
        locale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
    NSMutableArray *words = [NSMutableArray array];
    for (NSString *word in [folded componentsSeparatedByCharactersInSet:NSCharacterSet.alphanumericCharacterSet.invertedSet])
        if (word.length) [words addObject:word];
    return words.count ? [NSString stringWithFormat:@" %@ ", [words componentsJoinedByString:@" "]] : folded;
}

NSString *SGEchoMatchedURI(NSDictionary *response, NSArray<NSString *> *song) {
    if (![response isKindOfClass:NSDictionary.class] || song.count != 2) return nil;
    NSDictionary *tracks = response[@"tracks"];
    NSArray *items = [tracks isKindOfClass:NSDictionary.class] ? tracks[@"items"] : nil;
    if (![items isKindOfClass:NSArray.class]) return nil;
    for (NSDictionary *item in items) {
        if (![item isKindOfClass:NSDictionary.class] || !SGEchoSpotifyID(item[@"id"]) || [item[@"is_playable"] isEqual:@NO] ||
            ![item[@"artists"] isKindOfClass:NSArray.class] || ![phrase(item[@"name"]) isEqual:phrase(song.lastObject)]) continue;
        for (NSDictionary *artist in item[@"artists"])
            if ([artist isKindOfClass:NSDictionary.class] && [phrase(artist[@"name"]) isEqual:phrase(song.firstObject)])
                return [@"spotify:track:" stringByAppendingString:item[@"id"]];
    }
    return nil;
}

@implementation SGEchoRevision {
    NSString *_suggestedName;
    NSSet *_omitted;
}

- (instancetype)initWithSongs:(NSArray *)songs name:(NSString *)name request:(NSString *)request previous:(SGEchoRevision *)previous {
    if (!(self = [super init])) return nil;
    _previous = previous;
    _songs = [songs copy];
    _requests = [(previous.requests ?: @[]) arrayByAddingObject:request];
    _suggestedName = name;
    _name = previous && ![previous.name isEqual:previous->_suggestedName] ? previous.name : name;
    NSMutableSet *omitted = previous ? [previous->_omitted mutableCopy] : [NSMutableSet set];
    [previous.songs enumerateObjectsUsingBlock:^(NSArray *song, NSUInteger index, BOOL *stop) {
        if (previous.uris && !previous.uris[index].length) return;
        if ([previous.selected containsIndex:index]) [omitted removeObject:song];
        else [omitted addObject:song];
    }];
    _omitted = omitted;
    _selected = [NSMutableIndexSet indexSet];
    for (NSUInteger i = 0; i < songs.count; i++) if (![omitted containsObject:songs[i]]) [_selected addIndex:i];
    return self;
}

+ (instancetype)draft:(NSArray *)lines request:(NSString *)request previous:(SGEchoRevision *)previous {
    if (![lines isKindOfClass:NSArray.class] || lines.count > SGEchoListCount) return nil;
    NSString *name = trim(lines.firstObject);
    if (!name.length || name.length > 80 || [name rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].length) return nil;
    NSMutableArray *songs = [NSMutableArray array];
    NSMutableSet *seen = [NSMutableSet set];
    for (NSUInteger i = 1; i < lines.count; i++) {
        NSString *text = trim(lines[i]);
        if (text.length > 180 || [text containsString:@"://"] || [text containsString:@"spotify:"] ||
            [text rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].length) continue;
        NSArray *parts = [text componentsSeparatedByString:@"|"];
        NSString *artist = trim(parts.firstObject), *title = trim(parts.lastObject);
        if (parts.count != 2 || !artist.length || !title.length) continue;
        NSArray *identity = @[artist.lowercaseString, title.lowercaseString];
        if ([seen containsObject:identity]) continue;
        [seen addObject:identity];
        [songs addObject:@[artist, title]];
    }
    return songs.count < 3 ? nil : [[self alloc] initWithSongs:songs name:name request:request previous:previous];
}

+ (instancetype)history:(NSArray<SGPlay *> *)plays excluding:(NSSet *)hidden request:(NSString *)request previous:(SGEchoRevision *)previous {
    NSUInteger limit = 15;
    NSMutableArray *queries = [NSMutableArray array];
    for (NSString *message in [(previous.requests ?: @[]) arrayByAddingObject:request]) {
        NSString *query = phrase(message);
        [queries addObject:query];
        NSInteger count = query.integerValue;
        if (count >= 1 && count <= SGEchoSongLimit) limit = count;
    }
    NSMutableDictionary<NSString *, SGPlay *> *unique = [NSMutableDictionary dictionary];
    NSCountedSet *counts = [NSCountedSet set];
    for (SGPlay *play in plays) {
        if (![play.uri hasPrefix:@"spotify:track:"] || !SGEchoSpotifyID([play.uri substringFromIndex:@"spotify:track:".length])
            || !play.artist.length || !play.title.length || [hidden containsObject:play.uri]) continue;
        NSString *key = SGTrackKey(play);
        [counts addObject:key];
        unique[key] = play;
    }
    NSMutableArray<NSDictionary *> *pool = [NSMutableArray array];
    for (NSString *key in unique) {
        SGPlay *play = unique[key];
        NSString *artist = phrase(play.artist);
        double affinity = 0;
        BOOL excluded = NO;
        for (NSString *query in queries) {
            affinity *= .55;
            for (NSString *term in @[artist, phrase(play.title), phrase(play.album) ?: @""]) {
                if (!term.length || ![query containsString:term]) continue;
                if ([query containsString:[@" without" stringByAppendingString:term]] ||
                    [query containsString:[@" no" stringByAppendingString:term]] ||
                    [query containsString:[@" remove" stringByAppendingString:term]]) excluded = YES;
                else affinity += [term isEqual:artist] ? 65 : 42;
            }
        }
        if (!excluded) [pool addObject:@{@"play":play, @"artist":artist, @"score":@(affinity + MIN(6, [counts countForObject:key]))}];
    }
    NSCountedSet *used = [NSCountedSet set];
    NSMutableArray *songs = [NSMutableArray array], *uris = [NSMutableArray array];
    while (pool.count && songs.count < limit) {
        NSDictionary *best = nil;
        double high = -DBL_MAX;
        for (NSDictionary *row in pool) {
            double score = [row[@"score"] doubleValue] - 7 * (double)[used countForObject:row[@"artist"]];
            if (score > high || (score == high && ((SGPlay *)row[@"play"]).end > ((SGPlay *)best[@"play"]).end)) { high = score; best = row; }
        }
        SGPlay *pick = best[@"play"];
        [used addObject:best[@"artist"]];
        [songs addObject:@[pick.artist, pick.title]];
        [uris addObject:pick.uri];
        [pool removeObjectIdenticalTo:best];
    }
    if (!songs.count) return nil;
    SGEchoRevision *result = [[self alloc] initWithSongs:songs name:previous.requests.firstObject ?: request request:request previous:previous];
    [result reviewMatches:uris];
    return result;
}

- (BOOL)reviewMatches:(NSArray<NSString *> *)uris {
    if (uris.count != self.songs.count) return NO;
    NSMutableIndexSet *found = [NSMutableIndexSet indexSet];
    NSMutableSet *seen = [NSMutableSet set];
    NSMutableArray *matches = [NSMutableArray array];
    for (NSString *uri in uris) {
        BOOL valid = [uri hasPrefix:@"spotify:track:"] && SGEchoSpotifyID([uri substringFromIndex:@"spotify:track:".length]) && ![seen containsObject:uri];
        if (valid) { [found addIndex:matches.count]; [seen addObject:uri]; }
        [matches addObject:valid ? uri : @""];
    }
    if (!found.count) return NO;
    _uris = matches;
    for (NSUInteger i = 0; i < uris.count; i++) if (![found containsIndex:i]) [_selected removeIndex:i];
    return YES;
}

- (NSString *)shareText {
    if (!self.selected.count) return nil;
    NSMutableArray *lines = [NSMutableArray arrayWithObject:self.name];
    for (NSArray *song in [self.songs objectsAtIndexes:self.selected]) [lines addObject:[song componentsJoinedByString:@" — "]];
    return [lines componentsJoinedByString:@"\n"];
}
@end
