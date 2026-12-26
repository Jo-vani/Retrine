#import "EchoSpotify.h"
#import "EchoPlaylist.h"
#import <AuthenticationServices/ASWebAuthenticationSession.h>
#import <CommonCrypto/CommonDigest.h>

#import "SGDJTransport.h"

@interface SGEchoSpotify () <ASWebAuthenticationPresentationContextProviding>
@property (nonatomic, weak) UIWindow *window;
@property (nonatomic, strong) ASWebAuthenticationSession *login;
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, copy) NSString *token;
@property (nonatomic, strong) NSDate *expiry;
@end

static NSString *base64URL(const void *bytes, NSUInteger size) {
    NSString *text = [[NSData dataWithBytes:bytes length:size] base64EncodedStringWithOptions:0];
    return [[[text stringByReplacingOccurrencesOfString:@"+" withString:@"-"] stringByReplacingOccurrencesOfString:@"/" withString:@"_"]
            stringByReplacingOccurrencesOfString:@"=" withString:@""];
}

static NSString *nonce(void) {
    uint8_t bytes[32];
    arc4random_buf(bytes, sizeof bytes);
    return base64URL(bytes, sizeof bytes);
}

static NSString *form(NSDictionary<NSString *, NSString *> *fields) {
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:
        @"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~"];
    NSMutableArray *parts = [NSMutableArray array];
    for (NSString *key in fields)
        [parts addObject:[NSString stringWithFormat:@"%@=%@", key, [fields[key] stringByAddingPercentEncodingWithAllowedCharacters:allowed]]];
    return [parts componentsJoinedByString:@"&"];
}

@implementation SGEchoSpotify
- (instancetype)init {
    if ((self = [super init])) _session = [SGDJTransport session];
    return self;
}

- (void)dealloc {
    [_login cancel];
    [_session invalidateAndCancel];
}

+ (NSString *)redirectURI { return @"retrine-dj://callback"; }
- (ASPresentationAnchor)presentationAnchorForWebAuthenticationSession:(ASWebAuthenticationSession *)session { return self.window; }
- (BOOL)connected { return self.token.length && self.expiry.timeIntervalSinceNow > 30; }

- (void)request:(NSMutableURLRequest *)request done:(void (^)(NSDictionary *))done {
    __weak typeof(self) weakSelf = self;
    [[self.session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger status = [(NSHTTPURLResponse *)response statusCode];
        id json = !error && status >= 200 && status < 300 && data.length ?
            [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!weakSelf) return;
            if (status == 401) weakSelf.token = nil;
            done([json isKindOfClass:NSDictionary.class] ? json : nil);
        });
    }] resume];
}

- (void)connect:(NSString *)clientID window:(UIWindow *)window done:(void (^)(BOOL))done {
    if (!window || self.login || clientID.length != 32 ||
        [clientID rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"abcdefABCDEF0123456789"].invertedSet].length) {
        done(NO);
        return;
    }
    self.window = window;
    NSString *verifier = nonce(), *state = nonce(), *redirect = SGEchoSpotify.redirectURI;
    uint8_t digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(verifier.UTF8String, (CC_LONG)verifier.length, digest);
    NSString *query = form(@{@"client_id": clientID, @"response_type": @"code", @"redirect_uri": redirect,
        @"state": state, @"scope": @"playlist-modify-private", @"code_challenge_method": @"S256",
        @"code_challenge": base64URL(digest, sizeof digest)});
    NSURL *url = [NSURL URLWithString:[@"https://accounts.spotify.com/authorize?" stringByAppendingString:query]];
    __weak typeof(self) weakSelf = self;
    [[NSBundle bundleWithPath:@"/System/Library/Frameworks/AuthenticationServices.framework"] load];
    self.login = [[NSClassFromString(@"ASWebAuthenticationSession") alloc] initWithURL:url callbackURLScheme:[NSURL URLWithString:redirect].scheme
        completionHandler:^(NSURL *callback, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            SGEchoSpotify *owner = weakSelf;
            if (!owner) return;
            owner.login = nil;
            NSURLComponents *parts = callback ? [NSURLComponents componentsWithURL:callback resolvingAgainstBaseURL:NO] : nil;
            NSMutableDictionary *values = [NSMutableDictionary dictionary];
            for (NSURLQueryItem *item in parts.queryItems) {
                if (values[item.name]) { done(NO); return; }
                if (item.value) values[item.name] = item.value;
            }
            parts.query = nil;
            NSString *code = values[@"code"];
            if (error || ![parts.string isEqual:redirect] || ![state isEqual:values[@"state"]] || !code.length) {
                done(NO);
                return;
            }
            NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"https://accounts.spotify.com/api/token"]];
            request.HTTPMethod = @"POST";
            [request setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-Type"];
            request.HTTPBody = [form(@{@"grant_type": @"authorization_code", @"client_id": clientID, @"redirect_uri": redirect,
                                       @"code": code, @"code_verifier": verifier}) dataUsingEncoding:NSUTF8StringEncoding];
            [owner request:request done:^(NSDictionary *json) {
                weakSelf.token = [json[@"access_token"] isKindOfClass:NSString.class] ? json[@"access_token"] : nil;
                NSNumber *lifetime = json[@"expires_in"];
                weakSelf.expiry = [NSDate dateWithTimeIntervalSinceNow:[lifetime isKindOfClass:NSNumber.class] ? lifetime.doubleValue : 0];
                done(weakSelf.connected);
            }];
        });
    }];
    self.login.presentationContextProvider = self;
    self.login.prefersEphemeralWebBrowserSession = YES;
    if (![self.login start]) { self.login = nil; done(NO); }
}

- (void)api:(NSString *)path body:(NSDictionary *)body done:(void (^)(NSDictionary *))done {
    if (!self.connected) { done(nil); return; }
    NSURL *url = [NSURL URLWithString:[@"https://api.spotify.com/v1/" stringByAppendingString:path]];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    [request setValue:[@"Bearer " stringByAppendingString:self.token] forHTTPHeaderField:@"Authorization"];
    if (body) {
        request.HTTPMethod = @"POST";
        request.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
        [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    }
    [self request:request done:done];
}

- (void)search:(NSArray<NSArray<NSString *> *> *)songs results:(NSMutableArray *)results done:(void (^)(NSArray *))done {
    if (results.count == songs.count) { done(results.copy); return; }
    NSArray *song = songs[results.count];
    NSString *query = form(@{@"type": @"track", @"limit": @"10", @"q": [song componentsJoinedByString:@" "]});
    __weak typeof(self) weakSelf = self;
    [self api:[@"search?" stringByAppendingString:query] body:nil done:^(NSDictionary *json) {
        if (!json) { done(nil); return; }
        [results addObject:SGEchoMatchedURI(json, song) ?: @""];
        [weakSelf search:songs results:results done:done];
    }];
}

- (void)match:(NSArray<NSArray<NSString *> *> *)songs done:(void (^)(NSArray<NSString *> *))done {
    [self search:songs results:[NSMutableArray array] done:done];
}

- (void)save:(NSString *)name uris:(NSArray<NSString *> *)uris done:(void (^)(NSURL *, BOOL))done {
    if (!uris.count || uris.count > SGEchoSongLimit || !name.length) { done(nil, NO); return; }
    // Once the write starts, finish both requests together. Never retry an ambiguous write.
    [self api:@"me/playlists" body:@{@"name": name, @"public": @NO} done:^(NSDictionary *json) {
        NSString *identifier = json[@"id"];
        if (!SGEchoSpotifyID(identifier)) { done(nil, NO); return; }
        NSURL *link = [NSURL URLWithString:[@"https://open.spotify.com/playlist/" stringByAppendingString:identifier]];
        NSString *path = [NSString stringWithFormat:@"playlists/%@/items", identifier];
        [self api:path body:@{@"uris": uris} done:^(NSDictionary *result) {
            done(link, [result[@"snapshot_id"] isKindOfClass:NSString.class] && [result[@"snapshot_id"] length]);
        }];
    }];
}
@end
