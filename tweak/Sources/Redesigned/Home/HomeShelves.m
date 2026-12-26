// Home redesign: which shelf a shelf is. Spotify's feed names a shelf only in its heading (no id or URI reaches
// the view tree), so a shelf is known by what the heading says: "Recents", an artist's name, or the small line
// over a title ("More like" over an artist, stored as "More like …") so one switch covers that kind whoever the
// artist is today. The heading is a supplementary view of the shelf's own collection view, dequeued when the
// shelf lays out, so the shelf is laid out first, the way Native/Home/HomeDeclutter.x lays nested lists out
// before it reads them.
//
// Tree (out/sim/home/tree-before.txt, 9.1.90): TouchCancellingCollectionView > ... > SupplementaryItemView >
// UIView id=Components.UI.SectionHeadingHome > ... > NoIntrinsicContentSizeButton (a11y "More like  Chief Keef")
// > SPTEncoreLabels "More like " 11pt and "Chief Keef" 17pt, each over a UILabel id=Encore.Label-internal.
//
// The shelves seen lately are kept as identity -> date, so the settings page can list them when Home is not
// open. Threading: main thread only.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Home.h"
#import "Redesigned/Kit/SGRFocus.h"

static const NSTimeInterval kSeenFor = 30 * 24 * 3600, kSeenWriteEvery = 3600;
static char kHeadingKey;
char SGRHomeHeadingAsideKey;

static BOOL readable(UIView *heading, UIView *shelf) {
    if (!SGShownUnder(heading, shelf)) return NO;
    return (heading.alpha > 0 && !heading.accessibilityElementsHidden) ||
        objc_getAssociatedObject(heading, &SGRHomeHeadingAsideKey) != nil;
}

// The heading's labels: Spotify's only (the Kit's title in HomeHeadings.x has no identifier), the largest being
// the title and a smaller one above it the line over it.
static BOOL headingLabels(UIView *shelf, UILabel **title, UILabel **over) {
    if (![shelf isKindOfClass:UICollectionView.class]) return NO;
    UIView *heading = SGRFindByIdentifier(shelf, @"Components.UI.SectionHeadingHome", &kHeadingKey);
    if (!heading) {
        [shelf layoutIfNeeded];
        heading = SGRFindByIdentifier(shelf, @"Components.UI.SectionHeadingHome", &kHeadingKey);
    }
    if (heading && !readable(heading, shelf)) {
        heading = SGFirstView(shelf, ^BOOL(UIView *v) {
            return [v.accessibilityIdentifier isEqual:@"Components.UI.SectionHeadingHome"] && readable(v, shelf);
        });
    }
    if (!heading) return NO;
    // Top picks intentionally makes the heading transparent. Its labels still name the shelf.
    UIView *button = SGFirstView(heading, ^BOOL(UIView *v) {
        return SGClassNamed(object_getClass(v), @"NoIntrinsicContentSizeButton") && SGShownUnder(v, heading);
    });
    __block UILabel *largest = nil, *small = nil;
    SGForEachView(button ?: heading, ^(UIView *v) {
        if (![v isKindOfClass:UILabel.class] || ![v.accessibilityIdentifier containsString:@"Encore.Label"]) return;
        UILabel *label = (UILabel *)v;
        if (!label.text.length || !SGShownUnder(label, heading)) return;
        if (!largest || label.font.pointSize > largest.font.pointSize) {
            if (largest) small = largest;
            largest = label;
        } else if (!small || label.font.pointSize < small.font.pointSize) {
            small = label;
        }
    });
    *title = largest;
    *over = small;
    return largest != nil;
}

static NSString *trimmed(UILabel *label) {
    return [label.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
}

NSString *SGRHomeShelfIdentityFrom(NSString *small, NSString *title) {
    return small.length ? [small stringByAppendingString:@" …"] : title;
}

NSString *SGRHomeShelfIdentity(UIView *shelf) {
    UILabel *title = nil, *over = nil;
    if (!headingLabels(shelf, &title, &over)) return nil;
    return SGRHomeShelfIdentityFrom(trimmed(over), trimmed(title));
}

NSString *SGRHomeShelfTitle(UIView *shelf) {
    UILabel *title = nil, *over = nil;
    return headingLabels(shelf, &title, &over) ? trimmed(title) : nil;
}

// identity -> @{first: the date it was first seen, last: the date it was last seen}.
static NSMutableDictionary<NSString *, NSDictionary<NSString *, NSDate *> *> *seen(void) {
    static NSMutableDictionary *table;
    if (!table) {
        table = [NSMutableDictionary dictionary];
        NSDictionary *stored = [NSUserDefaults.standardUserDefaults dictionaryForKey:SGRKeyHomeShelvesSeen];
        NSDate *cutoff = [NSDate dateWithTimeIntervalSinceNow:-kSeenFor];
        for (NSString *identity in stored) {
            NSDictionary *dates = stored[identity];
            if (![identity isKindOfClass:NSString.class] || ![dates isKindOfClass:NSDictionary.class]) continue;
            NSDate *first = dates[@"first"], *last = dates[@"last"];
            if ([first isKindOfClass:NSDate.class] && [last isKindOfClass:NSDate.class] &&
                ([last compare:cutoff] == NSOrderedDescending || SGRHomeShelfHidden(identity))) table[identity] = dates;
        }
        // A preference outlives the history window and may have been restored without history.
        NSMutableArray *saved = [NSMutableArray array];
        NSString *from = SGRHomeTopPicksFrom();
        if (from) [saved addObject:from];
        for (NSString *key in NSUserDefaults.standardUserDefaults.dictionaryRepresentation) {
            if ([key hasPrefix:SGRKeyHomeShelfHidePrefix] && key.length > SGRKeyHomeShelfHidePrefix.length && SGHidden(key))
                [saved addObject:[key substringFromIndex:SGRKeyHomeShelfHidePrefix.length]];
        }
        for (NSString *identity in saved)
            if (!table[identity]) table[identity] = @{@"first": cutoff, @"last": cutoff};
    }
    return table;
}

static BOOL noteShelf(NSString *identity) {
    if (!identity.length) return NO;
    NSDictionary<NSString *, NSDate *> *dates = seen()[identity];
    // A pass of Home sees every shelf again; the store is written once an hour per shelf.
    if (dates && -dates[@"last"].timeIntervalSinceNow < kSeenWriteEvery) return NO;
    NSDate *now = [NSDate date];
    seen()[identity] = @{@"first": dates[@"first"] ?: now, @"last": now};
    if (!dates) SGLog(@"redesign home: shelf \"%@\" seen for the first time", identity);
    return YES;
}

static void saveShelves(void) {
    [NSUserDefaults.standardUserDefaults setObject:seen() forKey:SGRKeyHomeShelvesSeen];
}

// Each defaults write serializes the whole history and wakes every defaults observer.
void SGRHomeNoteShelves(NSArray<NSString *> *identities) {
    BOOL changed = NO;
    for (NSString *identity in identities) if (noteShelf(identity)) changed = YES;
    if (changed) saveShelves();
}

void SGRHomeNoteShelf(NSString *identity) {
    if (noteShelf(identity)) saveShelves();
}

// In the order first seen: Home's own order on the first day, a new shelf after the ones before it.
NSArray<NSString *> *SGRHomeShelvesSeen(void) {
    NSDictionary<NSString *, NSDictionary<NSString *, NSDate *> *> *table = seen();
    return [table.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
        return [table[a][@"first"] compare:table[b][@"first"]];
    }];
}

NSString *SGRHomeShelfHideKey(NSString *identity) {
    return [SGRKeyHomeShelfHidePrefix stringByAppendingString:identity];
}

BOOL SGRHomeShelfHidden(NSString *identity) {
    return identity.length > 0 && SGHidden(SGRHomeShelfHideKey(identity));
}

NSArray<NSString *> *SGRHomeHiddenShelves(void) {
    NSMutableArray *hidden = [NSMutableArray array];
    for (NSString *identity in seen()) if (SGRHomeShelfHidden(identity)) [hidden addObject:identity];
    return hidden;
}

void SGRHomeSelectShelf(NSString *identity) {
    if (identity) {
        SGRHomeNoteShelf(identity);
        if (SGRHomeShelfHidden(identity)) SGSetEnabled(SGRHomeShelfHideKey(identity), NO);
        [NSUserDefaults.standardUserDefaults setObject:identity forKey:SGRKeyHomeTopPicksFrom];
    } else [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyHomeTopPicksFrom];
    [NSNotificationCenter.defaultCenter postNotificationName:SGRHomeShelvesChanged object:nil];
}

void SGRHomeSetShelfShown(NSString *identity, BOOL shown) {
    if (!shown && [identity isEqualToString:SGRHomeTopPicksFrom()])
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGRKeyHomeTopPicksFrom];
    for (NSString *name in identity ? @[identity] : SGRHomeHiddenShelves()) {
        SGRHomeNoteShelf(name);
        SGSetEnabled(SGRHomeShelfHideKey(name), !shown);
    }
    [NSNotificationCenter.defaultCenter postNotificationName:SGRHomeShelvesChanged object:nil];
}

BOOL SGRHomeLook(void) {
    static int state = -1;
    if (state < 0) state = SGEnabled(SGRKeyHomeLook) ? 1 : 0;
    return state == 1;
}

BOOL SGRHomeShowcase(void) {
    return SGRHomeLook() && SGRLaunchLayout() == SGRLayoutShowcase;
}

BOOL SGRHomeShortcutGlassStored(void) {
    return SGFlag(SGRKeyHomeShortcutGlass, SGEnabled(SGRKeyHomeLook));
}

BOOL SGRHomeShortcutGlass(void) {
    static int state = -1;
    if (state < 0) state = SGRHomeShortcutGlassStored() ? 1 : 0;
    return state == 1;
}

NSString *SGRHomeTopPicksFrom(void) {
    NSString *from = [NSUserDefaults.standardUserDefaults stringForKey:SGRKeyHomeTopPicksFrom];
    return from.length ? from : nil;
}
