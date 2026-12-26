#import <Foundation/Foundation.h>

@interface SGDJTransport : NSObject <NSURLSessionTaskDelegate>
+ (NSURLSession *)session;
@end
