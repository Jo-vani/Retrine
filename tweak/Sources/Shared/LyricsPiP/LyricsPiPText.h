// Which text a lyrics PiP frame shows, decided apart from the view so it can be checked offline.
// Pure: lines and a position in, text out; no player, settings or rendering.
#import <Foundation/Foundation.h>
#import "Shared/Lyrics/Lyrics.h"

typedef NS_ENUM(NSInteger, SGLyricsPiPTextKind) {
    SGLyricsPiPTextNoLyrics,     // lines == nil
    SGLyricsPiPTextInstrumental, // empty lines, or a gap / finished word-timed line / empty or ♪ line
    SGLyricsPiPTextUntimed,      // lines exist but are not synced
    SGLyricsPiPTextLine,         // a sung line
};

// current/next are never nil on return (use @"" when there is nothing). For Untimed, current is the
// first line's text and next is @""; for Instrumental only next carries anything to show. The caller
// supplies the localized strings for NoLyrics, Instrumental and Untimed.
SGLyricsPiPTextKind SGLyricsPiPTextFor(NSArray<SGKaraokeLine *> *lines, NSInteger positionMs,
                                       NSString **current, NSString **next, SGKaraokeLine **selected,
                                       NSInteger *intervalStartMs, NSInteger *nextBoundaryMs);

@interface SGLyricsPiPVoice : NSObject
@property (nonatomic, copy) NSString *text, *backing, *pronunciation, *translation;
@property (nonatomic, copy) NSArray<SGKaraokeWord *> *words, *backingWords;
@property (nonatomic) SGKaraokeAlign align;
@end

@interface SGLyricsPiPSelection : NSObject
@property (nonatomic) SGLyricsPiPTextKind kind;
@property (nonatomic) NSInteger positionMs, startMs, boundaryMs;
@property (nonatomic, copy) NSString *current, *next;
@property (nonatomic, copy) NSArray<SGLyricsPiPVoice *> *voices;
@property (nonatomic) BOOL animated;
- (NSArray *)renderIdentityAnimated:(BOOL)animated;
@end

@interface SGLyricsPiPTimeline : NSObject
- (instancetype)initWithLines:(NSArray<SGKaraokeLine *> *)lines simulate:(BOOL)simulate
    pronunciation:(BOOL)pronunciation translation:(BOOL)translation;
- (SGLyricsPiPSelection *)selectionAt:(NSInteger)ms;
- (NSArray<SGLyricsPiPSelection *> *)changesFrom:(NSInteger)ms through:(NSInteger)end limit:(NSUInteger)limit;
@end
