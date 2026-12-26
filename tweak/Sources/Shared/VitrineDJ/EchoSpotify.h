#import <UIKit/UIKit.h>

@interface SGEchoSpotify : NSObject
@property (class, nonatomic, readonly) NSString *redirectURI;
@property (nonatomic, readonly) BOOL connected;
- (void)connect:(NSString *)clientID window:(UIWindow *)window done:(void (^)(BOOL))done;
- (void)match:(NSArray<NSArray<NSString *> *> *)songs done:(void (^)(NSArray<NSString *> *uris))done;
- (void)save:(NSString *)name uris:(NSArray<NSString *> *)uris done:(void (^)(NSURL *link, BOOL complete))done;
@end
