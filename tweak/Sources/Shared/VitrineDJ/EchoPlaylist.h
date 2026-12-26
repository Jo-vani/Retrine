#import <Foundation/Foundation.h>
@class SGPlay;

enum { SGEchoSongLimit = 20, SGEchoListCount = SGEchoSongLimit + 1 };
NSString *SGDJResolveBrain(NSString *setting, NSArray<NSString *> *providers, BOOL apple);
NSString *SGEchoPrompt(NSArray<NSString *> *requests);
BOOL SGEchoSpotifyID(NSString *value);
NSString *SGEchoMatchedURI(NSDictionary *response, NSArray<NSString *> *song);

@interface SGEchoRevision : NSObject
@property (nonatomic, readonly) NSArray<NSString *> *requests;
@property (nonatomic, readonly) NSArray<NSArray<NSString *> *> *songs;
@property (nonatomic, readonly) SGEchoRevision *previous;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, readonly) NSMutableIndexSet *selected;
@property (nonatomic, readonly) NSArray<NSString *> *uris;
@property (nonatomic, readonly) NSString *shareText;
+ (instancetype)draft:(NSArray *)lines request:(NSString *)request previous:(SGEchoRevision *)previous;
+ (instancetype)history:(NSArray<SGPlay *> *)plays excluding:(NSSet *)hidden request:(NSString *)request previous:(SGEchoRevision *)previous;
- (BOOL)reviewMatches:(NSArray<NSString *> *)uris;
@end
