#import "SGFanart.h"
#import "SGArtistLogoMedia.h"
#import "AnimatedArtwork.h"
#import "Core/SGPrefs.h"

#ifndef SG_VERSION
#define SG_VERSION "dev"
#endif

// A name search can confuse namesakes and a Spotify URL can have multiple current links.
static NSString *artistID(NSDictionary *response, NSString *resource) {
    if (![response[@"resource"] isEqual:resource] || ![response[@"relations"] isKindOfClass:NSArray.class]) return nil;
    NSString *match = nil;
    for (NSDictionary *rel in response[@"relations"]) {
        if (![rel isKindOfClass:NSDictionary.class] || ![rel[@"target-type"] isEqual:@"artist"] ||
            [rel[@"ended"] isEqual:@YES] || ![rel[@"artist"] isKindOfClass:NSDictionary.class]) continue;
        NSString *value = rel[@"artist"][@"id"];
        if (![value isKindOfClass:NSString.class]) continue;
        NSString *mbid = [[NSUUID alloc] initWithUUIDString:value].UUIDString.lowercaseString;
        if (!mbid || (match && ![match isEqual:mbid])) return nil;
        match = mbid;
    }
    return match;
}

static NSURL *logoURL(NSDictionary *response, NSString *mbid, NSURL *excluding) {
    NSString *returned = response[@"mbid_id"];
    if (returned && (![returned isKindOfClass:NSString.class] || ![returned.lowercaseString isEqual:mbid])) return nil;
    for (NSString *kind in @[@"hdmusiclogo", @"musiclogo"]) {
        if (![response[kind] isKindOfClass:NSArray.class]) continue;
        NSURL *best = nil;
        NSInteger score = -1;
        for (NSDictionary *row in response[kind]) {
            if (![row isKindOfClass:NSDictionary.class] || ![row[@"url"] isKindOfClass:NSString.class]) continue;
            NSURL *url = [NSURL URLWithString:row[@"url"]];
            if (![url.scheme.lowercaseString isEqual:@"https"] || ![url.host.lowercaseString isEqual:@"assets.fanart.tv"] ||
                url.user || url.password || url.port || url.query || url.fragment) continue;
            NSString *path = url.path;
            BOOL legacy = [path.stringByDeletingLastPathComponent isEqual:@"/fanart"];
            if ((!legacy && ![path hasPrefix:@"/fanart/music/"]) || ![path.pathExtension.lowercaseString isEqual:@"png"] ||
                [path.pathComponents containsObject:@".."]) continue;
            if ([url isEqual:excluding]) continue;
            id likes = row[@"likes"];
            NSInteger votes = [likes respondsToSelector:@selector(integerValue)] ? [likes integerValue] : 0;
            if (!best || votes > score) { best = url; score = votes; }
        }
        if (best) return best;
    }
    return nil;
}

typedef void (^LogoReply)(UIImage *, BOOL);
@interface SGFanartClient : NSObject <NSURLSessionTaskDelegate>
- (void)lookup:(NSString *)uri done:(LogoReply)done;
@end

@implementation SGFanartClient {
    NSURLSession *_session;
    NSCache *_cache;
    NSMutableDictionary<NSString *, NSMutableArray<LogoReply> *> *_waiting;
    NSMutableArray<dispatch_block_t> *_starts;
    BOOL _throttled;
    NSTimeInterval _retryAt;
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    _cache = [NSCache new];
    _cache.countLimit = 128;
    _cache.totalCostLimit = 12 * 1024 * 1024;
    _waiting = [NSMutableDictionary dictionary];
    _starts = [NSMutableArray array];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(reset:) name:SGFanartKeyDidChange object:nil];
    return self;
}

- (void)reset:(NSNotification *)note {
    [_session invalidateAndCancel];
    _session = nil;
    [_cache removeAllObjects];
    [_starts removeAllObjects];
    NSArray *pending = _waiting.allValues;
    [_waiting removeAllObjects];
    for (NSArray *group in pending) for (LogoReply reply in group) reply(nil, NO);
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
    willPerformHTTPRedirection:(NSHTTPURLResponse *)response newRequest:(NSURLRequest *)request
    completionHandler:(void (^)(NSURLRequest *))completion {
    completion(nil);
}

- (void)fetch:(NSURL *)url key:(NSString *)key image:(BOOL)image done:(void (^)(id, NSInteger))done {
    if (!_session) {
        NSURLSessionConfiguration *config = NSURLSessionConfiguration.ephemeralSessionConfiguration;
        config.URLCache = nil;
        config.HTTPShouldSetCookies = NO;
        config.timeoutIntervalForResource = 12;
        _session = [NSURLSession sessionWithConfiguration:config delegate:self delegateQueue:nil];
    }
    NSURLSession *session = _session;
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.allowsConstrainedNetworkAccess = SGFlag(SGKeyMotionLowData, NO);
    [request setValue:@"Retrine/" SG_VERSION " ( https://github.com/oneulddu/Retrine )" forHTTPHeaderField:@"User-Agent"];
    if ([url.host.lowercaseString isEqual:@"webservice.fanart.tv"]) {
        NSString *project = SGFanartProjectKey();
        if (project.length) [request setValue:project forHTTPHeaderField:@"api-key"];
        if (key.length) [request setValue:key forHTTPHeaderField:@"client-key"];
    }
    [[session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSHTTPURLResponse *http = [response isKindOfClass:NSHTTPURLResponse.class] ? (id)response : nil;
        NSInteger status = error ? 0 : http.statusCode;
        id result = nil;
        if (status == 200 && data.length && data.length <= 4 * 1024 * 1024) {
            if (image) result = SGArtistLogoFromFanart(data);
            else {
                id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
                if ([json isKindOfClass:NSDictionary.class]) result = json;
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (session != self->_session) return;
            if (status == 429 || status == 503) {
                NSInteger wait = [http valueForHTTPHeaderField:@"Retry-After"].integerValue;
                self->_retryAt = NSProcessInfo.processInfo.systemUptime + MAX(60, wait);
            }
            done(result, status);
        });
    }] resume];
}

// Space actual starts, even when the app resumes with several pending pages.
- (void)startNext {
    if (_throttled || !_starts.count) return;
    _throttled = YES;
    dispatch_block_t start = _starts.firstObject;
    [_starts removeObjectAtIndex:0];
    start();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1100 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        self->_throttled = NO;
        [self startNext];
    });
}

- (void)loadArtist:(NSString *)mbid key:(NSString *)key done:(LogoReply)done {
    NSURL *api = [NSURL URLWithString:[@"https://webservice.fanart.tv/v3.2/music/" stringByAppendingString:mbid]];
    [self fetch:api key:key image:NO done:^(NSDictionary *artist, NSInteger status) {
        NSURL *asset = logoURL(artist, mbid, nil);
        if (!asset) { done(nil, artist != nil || status == 404); return; }
        [self fetch:asset key:nil image:YES done:^(UIImage *image, NSInteger code) {
            if (image) { done(image, YES); return; }
            NSURL *alternate = (code == 200 || code == 404 || code == 410) ? logoURL(artist, mbid, asset) : nil;
            if (!alternate) { done(nil, NO); return; }
            [self fetch:alternate key:nil image:YES done:^(UIImage *other, NSInteger responseCode) {
                done(other, other != nil);
            }];
        }];
    }];
}

- (void)resolve:(NSString *)identifier key:(NSString *)key done:(LogoReply)done {
    if (NSProcessInfo.processInfo.systemUptime < _retryAt) { done(nil, NO); return; }
    NSString *resource = [@"https://open.spotify.com/artist/" stringByAppendingString:identifier];
    NSURLComponents *parts = [NSURLComponents componentsWithString:@"https://musicbrainz.org/ws/2/url"];
    parts.queryItems = @[[NSURLQueryItem queryItemWithName:@"resource" value:resource],
                         [NSURLQueryItem queryItemWithName:@"inc" value:@"artist-rels"],
                         [NSURLQueryItem queryItemWithName:@"fmt" value:@"json"]];
    [self fetch:parts.URL key:nil image:NO done:^(NSDictionary *links, NSInteger status) {
        NSString *mbid = artistID(links, resource);
        if (!mbid) { done(nil, links != nil || status == 404); return; }
        [self loadArtist:mbid key:key done:done];
    }];
}

- (void)lookup:(NSString *)uri done:(LogoReply)done {
    NSString *prefix = @"spotify:artist:";
    if (![uri hasPrefix:prefix] || uri.length != prefix.length + 22) { done(nil, YES); return; }
    NSString *identifier = [uri substringFromIndex:prefix.length];
    if ([identifier rangeOfString:@"[^A-Za-z0-9]" options:NSRegularExpressionSearch].length) { done(nil, YES); return; }
    id kept = [_cache objectForKey:uri];
    if (kept) { done(kept == NSNull.null ? nil : kept, YES); return; }
    if (_waiting[uri]) { [_waiting[uri] addObject:[done copy]]; return; }
    NSMutableArray *group = _waiting[uri] = [NSMutableArray arrayWithObject:[done copy]];
    __weak typeof(self) client = self;
    LogoReply finish = ^(UIImage *image, BOOL definitive) {
        SGFanartClient *owner = client;
        if (!owner || owner->_waiting[uri] != group) return;
        [owner->_waiting removeObjectForKey:uri];
        if (definitive) {
            NSUInteger cost = image ? CGImageGetBytesPerRow(image.CGImage) * CGImageGetHeight(image.CGImage) : 0;
            [owner->_cache setObject:image ?: (id)NSNull.null forKey:uri cost:cost];
        }
        for (LogoReply reply in group) reply(image, definitive);
    };
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *key = SGFanartKey();
        dispatch_async(dispatch_get_main_queue(), ^{
            if (self->_waiting[uri] != group) return;
            if (!key.length && !SGFanartProjectKey()) { finish(nil, YES); return; }
            [self->_starts addObject:^{ [client resolve:identifier key:key done:finish]; }];
            [self startNext];
        });
    });
}
@end

void SGFanartLogo(NSString *uri, LogoReply done) {
    if (!SGFlag(SGKeyFanartLogos, YES)) { done(nil, YES); return; }
    static SGFanartClient *client;
    if (!client) client = [SGFanartClient new];
    [client lookup:uri done:done];
}
