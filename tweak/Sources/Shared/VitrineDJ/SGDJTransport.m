#import "SGDJTransport.h"

@implementation SGDJTransport
+ (NSURLSession *)session {
    NSURLSessionConfiguration *config = NSURLSessionConfiguration.ephemeralSessionConfiguration;
    config.URLCache = nil;
    config.HTTPShouldSetCookies = NO;
    return [NSURLSession sessionWithConfiguration:config delegate:[self new] delegateQueue:nil];
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task willPerformHTTPRedirection:(NSHTTPURLResponse *)response
        newRequest:(NSURLRequest *)request completionHandler:(void (^)(NSURLRequest *))completion {
    completion(nil);
}
@end
