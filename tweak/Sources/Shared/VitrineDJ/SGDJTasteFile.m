#import "SGDJTasteFile.h"
#import "SGDJTaste.h"

static NSString *const format = @"retrine.dj.taste.1";
static const NSUInteger maxBytes = 16 * 1024 * 1024;

NSString *SGDJTasteFileName(NSUUID *identity) {
    return [NSString stringWithFormat:@"Retrine DJ %@.json", identity.UUIDString];
}

static BOOL timestamp(id value) {
    return [value isKindOfClass:NSNumber.class] && [value doubleValue] > 0 && [value doubleValue] < NSDate.distantFuture.timeIntervalSince1970;
}

static BOOL validMemory(NSDictionary *memory) {
    if (![memory isKindOfClass:NSDictionary.class] || ![memory[@"account"] isKindOfClass:NSString.class] || ![memory[@"account"] length] ||
        ![memory[@"told"] isKindOfClass:NSDictionary.class] || ![memory[@"forgot"] isKindOfClass:NSDictionary.class] ||
        ![memory[@"notes"] isKindOfClass:NSArray.class] || [memory[@"notes"] count] > SGDJNotesMost + SGDJHiddenMost) return NO;
    for (NSString *subject in memory[@"forgot"]) if (!subject.length || !timestamp(memory[@"forgot"][subject])) return NO;
    for (NSString *subject in memory[@"told"]) {
        NSDictionary *answer = memory[@"told"][subject];
        if (!subject.length || ![answer isKindOfClass:NSDictionary.class] || answer.count != 3 ||
            ![answer[@"name"] isKindOfClass:NSString.class] || !timestamp(answer[@"at"]) ||
            ![@[@(SGDJWordMore), @(SGDJWordLess), @(SGDJWordWrong)] containsObject:answer[@"word"]]) return NO;
    }
    for (NSString *line in memory[@"notes"]) {
        if (![line isKindOfClass:NSString.class] || ![line hasSuffix:@"\n"]) return NO;
        SGDJNote *note = [SGDJNote noteOf:[line substringToIndex:line.length - 1]];
        if (![note.line isEqual:line] || !timestamp(@(note.at)) || !isfinite(note.heard) || !isfinite(note.length) ||
            note.kind < -1 || note.kind >= SGDJKinds || note.end < SGDJEndFinished || note.end > SGDJEndOther ||
            [@"pqoluhsad" rangeOfString:[line substringToIndex:1]].location == NSNotFound) return NO;
    }
    return YES;
}

static NSDictionary *archiveAt(NSURL *file) {
    NSNumber *size, *regular, *symlink;
    if (![file getResourceValue:&regular forKey:NSURLIsRegularFileKey error:nil] || !regular.boolValue ||
        ![file getResourceValue:&symlink forKey:NSURLIsSymbolicLinkKey error:nil] || symlink.boolValue ||
        ![file getResourceValue:&size forKey:NSURLFileSizeKey error:nil] || size.unsignedLongLongValue > maxBytes) return nil;
    NSData *data = [NSData dataWithContentsOfURL:file];
    NSDictionary *archive = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
    if (![archive isKindOfClass:NSDictionary.class] || ![archive[@"format"] isEqual:format] ||
        ![archive[@"id"] isKindOfClass:NSString.class] || ![[NSUUID alloc] initWithUUIDString:archive[@"id"]] ||
        !validMemory(archive[@"memory"])) return nil;
    return archive;
}

NSDictionary *SGDJTasteFileRead(NSURL *file, NSString *account) {
    if (!file.isFileURL || !account.length) return nil;
    __block NSDictionary *memory;
    [[NSFileCoordinator new] coordinateReadingItemAtURL:file options:NSFileCoordinatorReadingWithoutChanges error:nil byAccessor:^(NSURL *url) {
        memory = archiveAt(url)[@"memory"];
    }];
    return [memory[@"account"] isEqual:account] ? memory : nil;
}

BOOL SGDJTasteFileWrite(NSURL *folder, NSUUID *identity, NSDictionary *memory, BOOL create, BOOL (^current)(void)) {
    if (!folder.isFileURL || !identity || !validMemory(memory)) return NO;
    NSDictionary *archive = @{@"format":format, @"id":identity.UUIDString, @"memory":memory};
    NSData *data = [NSJSONSerialization dataWithJSONObject:archive options:0 error:nil];
    if (!data.length || data.length > maxBytes) return NO;
    NSURL *file = [folder URLByAppendingPathComponent:SGDJTasteFileName(identity)];
    __block BOOL saved = NO;
    [[NSFileCoordinator new] coordinateWritingItemAtURL:file options:0 error:nil byAccessor:^(NSURL *target) {
        if (!create) {
            NSDictionary *old = archiveAt(target);
            if ([identity.UUIDString isEqual:old[@"id"]] && [memory[@"account"] isEqual:old[@"memory"][@"account"]] && current())
                saved = [data writeToURL:target options:NSDataWritingAtomic error:nil];
            return;
        }
        NSURL *temporary = [target.URLByDeletingLastPathComponent URLByAppendingPathComponent:NSUUID.UUID.UUIDString];
        if (![data writeToURL:temporary options:NSDataWritingWithoutOverwriting error:nil]) return;
        saved = current() && [NSFileManager.defaultManager moveItemAtURL:temporary toURL:target error:nil];
        if (!saved) [NSFileManager.defaultManager removeItemAtURL:temporary error:nil];
    }];
    return saved;
}
