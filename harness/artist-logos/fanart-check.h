static NSString *personal, *project;
static BOOL missingAsset;
static NSUInteger requests;
static NSString *const mbid = @"00000000-0000-0000-0000-000000000001";

NSString *SGFanartProjectKey(void) { return project; }
NSString *SGFanartKey(void) { HARNESS_CHECK(!NSThread.isMainThread); return personal; }
BOOL SGFanartSaveKey(NSString *key) {
    personal = key;
    [NSNotificationCenter.defaultCenter postNotificationName:SGFanartKeyDidChange object:nil];
    return YES;
}

@interface LogoProtocol : NSURLProtocol
@end
@implementation NSURLSessionConfiguration (FanartFixture)
+ (instancetype)fixtureFanartSession {
    NSURLSessionConfiguration *config = self.ephemeralSessionConfiguration;
    config.protocolClasses = @[LogoProtocol.class];
    return config;
}
@end

@implementation LogoProtocol
+ (BOOL)canInitWithRequest:(NSURLRequest *)request { return YES; }
+ (NSURLRequest *)canonicalRequestForRequest:(NSURLRequest *)request { return request; }
- (void)stopLoading {}
- (void)startLoading {
    requests++;
    NSURL *url = self.request.URL;
    HARNESS_CHECK([url.scheme isEqual:@"https"] && (personal || project));
    HARNESS_CHECK(!personal || ![url.absoluteString containsString:personal]);
    HARNESS_CHECK(!project || ![url.absoluteString containsString:project]);
    NSString *apiKey = [self.request valueForHTTPHeaderField:@"api-key"];
    NSString *key = [self.request valueForHTTPHeaderField:@"client-key"];
    NSData *data = nil;
    if ([url.host isEqual:@"musicbrainz.org"]) {
        HARNESS_CHECK(!apiKey && !key && [url.path isEqual:@"/ws/2/url"]);
        NSMutableDictionary *params = [NSMutableDictionary dictionary];
        for (NSURLQueryItem *item in [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO].queryItems)
            params[item.name] = item.value;
        NSString *resource = params[@"resource"];
        HARNESS_CHECK([params[@"inc"] isEqual:@"artist-rels"] && [params[@"fmt"] isEqual:@"json"]);
        HARNESS_CHECK([resource hasPrefix:@"https://open.spotify.com/artist/000000000000000000000"]);
        NSDictionary *link = @{@"target-type":@"artist", @"artist":@{@"id":mbid}};
        NSDictionary *other = @{@"target-type":@"artist", @"artist":@{@"id":NSUUID.UUID.UUIDString}};
        NSArray *relations = [resource hasSuffix:@"1"] ? @[link] : @[link,other];
        data = [NSJSONSerialization dataWithJSONObject:@{@"resource":resource, @"relations":relations} options:0 error:nil];
    } else if ([url.host isEqual:@"webservice.fanart.tv"]) {
        HARNESS_CHECK(project ? [apiKey isEqual:project] : !apiKey);
        HARNESS_CHECK(personal ? [key isEqual:personal] : !key);
        HARNESS_CHECK([url.path isEqual:[@"/v3.2/music/" stringByAppendingString:mbid]]);
        NSArray *hd = @[@{@"url":@"https://example.org/wrong.png", @"likes":@900},
                        @{@"url":@"https://assets.fanart.tv/fanart/music/low.png", @"likes":@2},
                        @{@"url":@"https://assets.fanart.tv/fanart/music/right.png", @"likes":@"15"},
                        @{@"url":@"https://assets.fanart.tv/fanart/legacy.png", @"likes":project ? @30 : @1},
                        @{@"url":@"https://assets.fanart.tv/fanart/other/wrong.png", @"likes":@800}];
        NSDictionary *record = @{@"mbid_id":mbid, @"hdmusiclogo":hd, @"musiclogo":@[hd[1]]};
        data = [NSJSONSerialization dataWithJSONObject:record options:0 error:nil];
    } else {
        BOOL fail = project && !personal && !missingAsset;
        NSString *expected = project && (personal || fail) ? @"https://assets.fanart.tv/fanart/legacy.png" : @"https://assets.fanart.tv/fanart/music/right.png";
        HARNESS_CHECK(!apiKey && !key && [url.absoluteString isEqual:expected]);
        if (fail) {
            missingAsset = YES;
            data = [@"Invalid PNG" dataUsingEncoding:NSUTF8StringEncoding];
        } else data = [NSData dataWithContentsOfURL:file(@"mark.png")];
    }
    NSHTTPURLResponse *response = [[NSHTTPURLResponse alloc] initWithURL:url statusCode:200 HTTPVersion:nil headerFields:nil];
    [self.client URLProtocol:self didReceiveResponse:response cacheStoragePolicy:NSURLCacheStorageNotAllowed];
    [self.client URLProtocol:self didLoadData:data];
    [self.client URLProtocolDidFinishLoading:self];
}
@end

static void fanart(void) {
    __block BOOL complete = NO;
    SGFanartLogo(a, ^(UIImage *image, BOOL definitive) {
        HARNESS_CHECK(!image && definitive); complete = YES;
    });
    HARNESS_AWAIT(complete);
    HARNESS_CHECK(!requests);
    SGFanartSaveKey(NSUUID.UUID.UUIDString);
    appleOn = YES; lookups = [NSMutableArray array];
    LogoDisplay *display = [LogoDisplay new];
    SGRArtistLogoBinding *binding = [[SGRArtistLogoBinding alloc] initWithInfo:(id)display
        current:^BOOL(NSString *uri, NSString *name){ return YES; }
        choose:^(NSString *uri, NSString *name, SGArtistLogoEdit *edit, BOOL (^current)(void)){}];
    [binding bindURI:a name:@"Echo"];
    HARNESS_AWAIT(lookups.count == 1);
    UIImage *apple = [UIImage imageWithContentsOfFile:file(@"blue.png").path];
    ((LogoAnswer)lookups.lastObject)(apple, YES);
    HARNESS_CHECK(display.image == apple && !requests);
    [binding detach]; [binding bindURI:a name:@"Echo"];
    HARNESS_AWAIT(lookups.count == 2);
    ((LogoAnswer)lookups.lastObject)(nil, YES);
    __block UIImage *mirror;
    SGFanartLogo(a, ^(UIImage *image, BOOL definitive) { HARNESS_CHECK(definitive); mirror = image; });
    HARNESS_AWAIT(mirror && display.image == mirror);
    HARNESS_CHECK(requests == 3 && CGImageGetWidth(mirror.CGImage) == 4 && CGImageGetHeight(mirror.CGImage) == 1);
    [binding bindURI:a name:@"Echo Live"];
    HARNESS_AWAIT(lookups.count == 3);
    HARNESS_CHECK(!display.image);
    ((LogoAnswer)lookups.lastObject)(nil, NO);
    HARNESS_AWAIT(display.image == mirror);
    HARNESS_CHECK(requests == 3);
    complete = NO;
    SGFanartLogo(b, ^(UIImage *image, BOOL definitive) { HARNESS_CHECK(!image && definitive); complete = YES; });
    HARNESS_AWAIT(complete);
    HARNESS_CHECK(requests == 4);
    SGFanartSaveKey(nil);
    HARNESS_CHECK(!display.image);
    complete = NO;
    SGFanartLogo(a, ^(UIImage *image, BOOL definitive) { HARNESS_CHECK(!image); complete = YES; });
    HARNESS_AWAIT(complete);
    HARNESS_CHECK(requests == 4);
    [binding retire];
    project = NSUUID.UUID.UUIDString;
    SGFanartSaveKey(nil);
    mirror = nil;
    SGFanartLogo(a, ^(UIImage *image, BOOL definitive) { HARNESS_CHECK(definitive); mirror = image; });
    HARNESS_AWAIT(mirror != nil);
    HARNESS_CHECK(missingAsset && requests == 8);
    CatalogFlags = @{SGKeyFanartLogos:@NO};
    complete = NO;
    SGFanartLogo(a, ^(UIImage *image, BOOL definitive) { HARNESS_CHECK(!image && definitive); complete = YES; });
    HARNESS_CHECK(complete && requests == 8);
    CatalogFlags = nil;
    SGFanartSaveKey(NSUUID.UUID.UUIDString);
    appleOn = NO;
    binding = openArtist(display, a);
    HARNESS_AWAIT(display.image);
    HARNESS_CHECK(requests == 11);
    [binding retire];
}
