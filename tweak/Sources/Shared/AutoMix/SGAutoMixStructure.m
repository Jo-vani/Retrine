#import "SGAutoMixStructure.h"
#import "AutoMix.h"
#import "Shared/SpotifyMetadata/SGSpotifyAlbumIdentity.h"
#import "Shared/SpotifyMetadata/SGSpotifyMetadata.h"

static double value(id number) {
    return [number isKindOfClass:NSNumber.class] ? [number doubleValue] : NAN;
}

@implementation SGAutoMixSongMap {
    double _tempo, _entry, _exit;
    NSArray<NSNumber *> *_bars;
}

+ (instancetype)read:(id)analysis {
    if (![analysis isKindOfClass:NSDictionary.class]) return nil;
    NSDictionary *track = analysis[@"track"];
    NSArray *bars = analysis[@"bars"], *sections = analysis[@"sections"];
    if (![track isKindOfClass:NSDictionary.class] || ![bars isKindOfClass:NSArray.class] ||
        ![sections isKindOfClass:NSArray.class]) return nil;
    double duration = value(track[@"duration"]), tempo = value(track[@"tempo"]);
    if (!(isfinite(duration) && duration > 0 && isfinite(tempo) && tempo > 0)) return nil;
    NSMutableArray *grid = [NSMutableArray array];
    for (NSDictionary *bar in bars) {
        if (![bar isKindOfClass:NSDictionary.class]) continue;
        double start = value(bar[@"start"]);
        if (start >= 0 && start < duration && (!grid.count || start > [grid.lastObject doubleValue])) [grid addObject:@(start)];
    }
    if (!grid.count) return nil;
    SGAutoMixSongMap *map = [self new];
    map->_duration = duration;
    map->_tempo = tempo;
    map->_bars = grid;
    double loudest = -INFINITY, previous = -1;
    for (NSDictionary *section in sections) {
        if (![section isKindOfClass:NSDictionary.class]) return nil;
        double start = value(section[@"start"]), level = value(section[@"loudness"]);
        if (!isfinite(level) || !(start >= 0 && start > previous && start < duration)) return nil;
        previous = start;
        loudest = fmax(loudest, level);
    }
    for (NSUInteger i = 0; i < sections.count; ++i) {
        double start = value(sections[i][@"start"]), level = value(sections[i][@"loudness"]);
        if (level >= loudest - 3)
            map->_exit = i + 1 < sections.count ? value(sections[i + 1][@"start"]) : duration;
        if (!map->_entry && i && start >= 8 && start < duration / 2 && level >= loudest - 2)
            map->_entry = start;
    }
    return map;
}

- (double)snap:(double)time minimum:(double)minimum maximum:(double)maximum {
    double nearest = time, distance = INFINITY;
    if (time == minimum || time == maximum) return time;
    for (NSNumber *bar in _bars) {
        double start = bar.doubleValue;
        if (start > maximum) break;
        if (start >= minimum && fabs(start - time) < distance) {
            nearest = start;
            distance = fabs(start - time);
        }
    }
    return nearest;
}

- (SGAutoMixStructure)structureForExit:(BOOL)exit seconds:(double)seconds {
    double end = _duration - seconds;
    double cue = exit ? (_exit >= _duration / 2 && _exit < end - 1 ? _exit : end) : _entry;
    return (SGAutoMixStructure){_duration, [self snap:cue minimum:exit ? seconds : 0 maximum:end], _tempo};
}
@end

static NSMutableDictionary<NSString *, id> *maps;

SGAutoMixSongMap *SGAutoMixMap(NSString *uri) {
    id map = uri ? maps[uri] : nil;
    return map == NSNull.null ? nil : map;
}

void SGAutoMixAskStructure(NSString *from, NSString *to) {
    if (!from || !to) {
        maps = nil;
        return;
    }
    if (!maps) maps = [NSMutableDictionary dictionary];
    for (NSString *uri in maps.allKeys)
        if (![uri isEqual:from] && ![uri isEqual:to]) [maps removeObjectForKey:uri];
    for (NSString *uri in @[from, to]) {
        if (maps[uri] || !SGSpotifyValidURI(uri, @"track")) continue;
        maps[uri] = NSNull.null;
        NSString *identifier = [uri substringFromIndex:@"spotify:track:".length];
        NSString *path = [NSString stringWithFormat:@"audio-attributes/v1/audio-analysis/%@?format=json", identifier];
        SGSpotifyJSON(path, ^(id json, NSInteger status) {
            if (maps[uri] != NSNull.null || status != 200) return;
            SGAutoMixSongMap *map = [SGAutoMixSongMap read:json];
            if (!map) return;
            maps[uri] = map;
            [NSNotificationCenter.defaultCenter postNotificationName:SGTransitionSettingsDidChangeNotification object:nil];
        });
    }
}
