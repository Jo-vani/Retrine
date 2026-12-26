// A page of sections of rows, the shape of every feature's settings page.
#import "SGPage.h"

typedef NS_ENUM(NSInteger, SGActionStyle) {
    SGActionStyleDo,
    SGActionStyleEdit,
    SGActionStyleLeave,
    SGActionStyleErase,
    SGActionStylePlain,
};

// A row is a switch when it has a key (or a readSwitch), a link to another page when it has a page and a slider when it has
// a number. A flag row
// switches one of Spotify's remote-config flags: on forces it (off for a forceOff row, which is how
// a flag Spotify ships on is turned off), the switch off leaves Spotify's own value. A row
// with a value reads one out on the right and is asked again while the page is open; a page row
// with a value reads it out too, next to the chevron, and is asked when the page appears. A row
// with an action runs it when tapped.
@interface SGModRow : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
// More words the search finds this row by, after its title, subtitle and the pages above it: the names a setting is
// looked for by and its title does not hold ("CarPlay" for the Activity card), one per line in this language.
@property (nonatomic, copy) NSString *searchKeywords;
@property (nonatomic, copy) NSString *searchDescendantKeywords;   // former breadcrumb of a moved top-level page
@property (nonatomic) BOOL searchLinkOnly;   // the destination is indexed through its own top-level row
@property (nonatomic) BOOL searchExcluded;   // a second presentation of a setting indexed elsewhere
// What the search remembers the row as, when it was opened from its results: a name that does not change with the
// language and is the same for the same setting every launch. A switch row's own key does that already; this is for
// a row without one (a page row, a menu or an action), and a look's own setting names its look in it
// ("spotifyglass.redesign.accent") while a setting both looks share does not ("page.vibrations"). A row with
// neither a key nor this is not remembered.
@property (nonatomic, copy) NSString *searchIdentifier;
@property (nonatomic, copy) NSString *key;
@property (nonatomic) BOOL defaultOn;
@property (nonatomic) BOOL flag;
@property (nonatomic) BOOL forceOff;
@property (nonatomic, copy) UIViewController *(^page)(void);
// A page backed by asynchronous data can defer its search pass until its rows are available.
@property (nonatomic, copy) void (^whenPageReady)(dispatch_block_t ready);
@property (nonatomic, copy) NSString *(^value)(void);
@property (nonatomic, copy) void (^action)(void);
@property (nonatomic) SGActionStyle actionStyle;
@property (nonatomic, copy) NSString *warning;
@property (nonatomic, copy) void (^changed)(BOOL on);   // after the switch is stored; the page reloads
@property (nonatomic, strong) UIColor *color;   // title, subtitle and symbol, for a warning row
@property (nonatomic, copy) NSString *symbol;
@property (nonatomic) BOOL showsSymbol;
@property (nonatomic, strong) UIImage *tileImage;
@property (nonatomic, strong) UIColor *tint;   // the square under the symbol, gray when nil (SGWithTile)
// A switch row that changes the whole app draws SGGlowSwitch instead of a UISwitch.
@property (nonatomic) BOOL glows;
// The switch shows the opposite of what is stored under its key (SGShownRow).
@property (nonatomic) BOOL inverted;
// A switch row whose value lives somewhere other than a key of its own (SGBlockSwitchRow): read and stored through
// these instead of the key.
@property (nonatomic, copy) BOOL (^readSwitch)(void);
@property (nonatomic, copy) void (^storeSwitch)(BOOL on);
// The ⓘ beside the row's control shows info under the title or opens custom help.
@property (nonatomic, copy) NSString *info;
@property (nonatomic, copy) void (^help)(void);
// What a switch row changes, drawn: its ⓘ shows the two pictures, Off and On, in place of `info`, and a tap on one
// sets the switch.
@property (nonatomic, copy) UIImage *(^looks)(BOOL on, CGSize size);
// The row shows only while this answers YES, asked again whenever a switch on the page is flipped, the
// page comes back from a choice's list or it is told to (-refreshVisibility): the row fades in or out where
// it sits. Nil shows it always. A row that only waits on a switch takes `waitsOn` instead.
@property (nonatomic, copy) BOOL (^visible)(void);
// The key of a switch row on the same page this row works under: while that switch is off the row stays
// where it is, grayed out, and a tap on it nudges the switch.
@property (nonatomic, copy) NSString *waitsOn;
@property (nonatomic, copy) BOOL (^lacks)(void);
@property (nonatomic, copy) NSString *dimsWithout;   // dimmed but still editable
@property (nonatomic) BOOL needsRestart;
@property (nonatomic) BOOL appliesAtOnce;
@property (nonatomic, copy) void (^willChange)(void);
// A choice row (SGChoiceRow): its page is the list of its choices, not a page of rows of its own.
@property (nonatomic) BOOL choice;
// A choice row's: a line under each name in its list, in the same order, and what runs once one is stored.
// A picture row shows the picked one's under its cards, in the room of the longest, so a pick moves no row.
@property (nonatomic, copy) NSArray<NSString *> *choiceNotes;
@property (nonatomic, copy) UIImage *(^choiceThumbnail)(NSUInteger index);
@property (nonatomic, copy) NSString *choiceFooter;   // under a choice row's list
@property (nonatomic, copy) void (^chosen)(NSInteger index);
// A slider row's (SGSliderRow): its range and step, and the blocks that read its number, store one and
// write one out.
@property (nonatomic) double minimum, maximum, step;
@property (nonatomic, copy) double (^number)(void);
@property (nonatomic, copy) void (^setNumber)(double value);
@property (nonatomic, copy) NSString *(^format)(double value);
// The number that changes nothing, when it is not at an end: a dot under the track marks it, and the thumb catches there.
@property (nonatomic, copy) NSNumber *neutral;
// A menu row's (SGMenuRow): the names its pull-down menu offers, the current one being whichever `value` reads.
@property (nonatomic, copy) NSArray<NSString *> *menu;
@property (nonatomic, copy) NSString *menuKey;
@property (nonatomic) NSInteger menuFallback;
@property (nonatomic, copy) NSArray<NSString *> *segments;
@property (nonatomic, copy) NSInteger (^segmentIndex)(void);
@property (nonatomic, copy) void (^setSegmentIndex)(NSInteger index);
// A drawing at the leading edge of a switch, choice or menu row, in place of its symbol.
@property (nonatomic, copy) UIImage *(^thumbnail)(CGSize size);
// A picture row's (SGPictureRow), with `segments`, `segmentIndex` and `setSegmentIndex`: the drawing on each card.
@property (nonatomic, copy) UIImage *(^picture)(NSInteger index, CGSize size);
@property (nonatomic, strong) UIView *preview;
@property (nonatomic, copy) BOOL (^canDelete)(NSInteger index);
@property (nonatomic, copy) void (^deleteChoice)(NSInteger index);
@property (nonatomic) BOOL picturesLead;
// A picture row whose pictures are app icons: small squares with a home screen icon's corners, their names in small type.
@property (nonatomic) BOOL iconPictures;
// `picture` is slow to draw and safe off the main thread: the page opens at once and each card fills in as it is drawn.
@property (nonatomic) BOOL slowPicture;
// The size of a picture row's pictures, in place of the one its width gives: small swatches.
@property (nonatomic) CGSize pictureSize;
// What a picture row's drawings follow besides their index: each is drawn again when this answers something new.
@property (nonatomic, copy) NSString *(^pictureState)(void);
// What `thumbnail` and `picture` have drawn for this row, so each is drawn once.
@property (nonatomic, readonly) NSMutableDictionary<NSString *, UIImage *> *drawn;
// The row's own cell, asked for each time the row is drawn, in place of everything else the page would draw. The cell
// sizes itself with constraints.
@property (nonatomic, copy) UITableViewCell *(^cell)(UITableView *table);
// A small rounded square of this color before the row's value.
@property (nonatomic, copy) UIColor *(^swatch)(void);
// One of a few rows picked from on the page itself (an action row each): a checkmark against it while this answers
// YES, read as the row is drawn, so its action reloads the table.
@property (nonatomic, copy) BOOL (^checked)(void);
// What the row's New mark is remembered under once it has been seen (SGWithNew); nil, the default, shows none.
@property (nonatomic, copy) NSString *markedNewAs;
@end

@interface SGModSection : NSObject
@property (nonatomic, copy) NSString *title;
// What the settings search calls the section in place of its heading, for rows whose names say too little alone.
@property (nonatomic, copy) NSString *searchTitle;
@property (nonatomic, copy) NSArray<SGModRow *> *rows;
@property (nonatomic, copy) NSString *footer;
@end

@interface SGModPage : SGPage
- (instancetype)initWithTitle:(NSString *)title intro:(NSString *)intro sections:(NSArray<SGModSection *> *)sections footer:(NSString *)footer;
- (void)updateIntro:(NSString *)intro sections:(NSArray<SGModSection *> *)sections;
// Asks every row's `visible` again, after something other than a switch on the page changed what it reads.
- (void)refreshVisibility;
// Refresh dynamic rows and their displayed values without reloading the table.
- (void)tick;
- (void)leadWithPreview:(UIView *)preview below:(NSArray<UIView *> *)below;
- (BOOL)previewStays;
- (void)ringInPreview:(UIView *(^)(void))part;
- (CGFloat)layOutHeaderForWidth:(CGFloat)width;
// Rows draw their symbol on a colored tile; off, the default, they show none. Mod Settings' main page has them.
@property (nonatomic) BOOL tiles;
// The sections as the page was given them, every row whether it shows now or not (SGSettingsSearch reads them).
@property (nonatomic, readonly) NSArray<SGModSection *> *sections;
// A search field floats above the player and finds rows on this page and the pages its rows open.
// Set before the page loads; the page's intro, if any, gives way to the field.
@property (nonatomic) BOOL searchable;
// The first row showing with this title is scrolled to the middle and lit for a moment: at once when the page is
// on screen, else as it appears.
- (void)revealRowTitled:(NSString *)title;
- (void)revealRowTitled:(NSString *)title identifier:(NSString *)identifier;
@end

// A marker, not a visible note, for a page or section whose switches the hooks read at launch.
NSString *SGRestartNoteText(void);
#define SGRestartNote SGRestartNoteText()

SGModRow *SGSwitchRow(NSString *title, NSString *subtitle, NSString *key);   // on until switched off
SGModRow *SGHideRow(NSString *title, NSString *subtitle, NSString *key);     // off until switched on
// A part of Spotify the mod can take away, named for the part and shown on: turning it off stores YES under
// `hideKey`, the way SGHideRow does, so a reset (stock) shows the part again.
SGModRow *SGShownRow(NSString *title, NSString *subtitle, NSString *hideKey);
SGModRow *SGHiddenAtFirstRow(NSString *title, NSString *subtitle, NSString *hideKey);
SGModRow *SGFormerly(SGModRow *row, NSString *name);
// A switch for something the mod adds rather than takes away: off until it is asked for.
SGModRow *SGOptionRow(NSString *title, NSString *subtitle, NSString *key);
// The same switch for a value kept elsewhere (an entry of a dictionary): `get` reads it as the row is drawn, `set`
// stores a flip, then `changed` runs and the page reloads as for any switch. Nothing is waited on it (`waitsOn` names
// a key) and the search remembers it only by a searchIdentifier.
SGModRow *SGBlockSwitchRow(NSString *title, NSString *subtitle, BOOL (^get)(void), void (^set)(BOOL on));
SGModRow *SGFlagRow(NSString *title, NSString *key);   // forces one of Spotify's flags on
SGModRow *SGKillRow(NSString *title, NSString *key);   // forces a flag Spotify ships on off
SGModRow *SGShownFlagRow(NSString *title, NSString *key);
SGModRow *SGStatRow(NSString *title, NSString *(^value)(void));
SGModRow *SGActionRow(NSString *title, NSString *subtitle, void (^action)(void));
SGModRow *SGEraseRow(NSString *title, NSString *subtitle, void (^action)(void));
SGModRow *SGWithStyle(SGModRow *row, SGActionStyle style);
// Red, with a warning symbol: something is wrong and tapping the row says what to do about it.
SGModRow *SGWarningRow(NSString *title, NSString *subtitle, void (^action)(void));
SGModRow *SGPageRow(NSString *title, UIViewController *(^page)(void));
// A setting picked from a list of names, stored under `key` as the index into it: the row reads the
// name of the current one out and opens a list of them, a checkmark against that one.
SGModRow *SGChoiceRow(NSString *title, NSString *subtitle, NSString *key, NSArray<NSString *> *choices, NSInteger fallback);
// A number on a slider under the row's title, written out by `format` on the right: the thumb snaps to
// `step` and each step is stored through `set` as the thumb reaches it, so a setting applying as it
// changes applies while it is dragged. `subtitle` may be nil.
SGModRow *SGSliderRow(NSString *title, NSString *subtitle, double minimum, double maximum, double step,
                      double (^get)(void), void (^set)(double value), NSString *(^format)(double value));
// A setting picked from a short list without leaving the page: the value is a button whose pull-down menu
// lists `choices`, a checkmark against the one `value` reads, and picking one runs `chosen` with its index,
// after which the page reads every row again.
SGModRow *SGMenuRow(NSString *title, NSArray<NSString *> *choices, NSString *(^value)(void), void (^chosen)(NSInteger index));
SGModRow *SGPickRow(NSString *title, NSString *subtitle, NSString *key, NSArray<NSString *> *choices, NSInteger fallback);
SGModRow *SGPictureRow(NSString *title, NSArray<NSString *> *choices, NSInteger (^get)(void), void (^set)(NSInteger index),
                       UIImage *(^picture)(NSInteger index, CGSize size));
SGModRow *SGNeedsRestart(SGModRow *row);
SGModRow *SGAppliesAtOnce(SGModRow *row);
// The system color picker in a page sheet, opaque colors only: the checkmark hands 0xRRGGBB to `picked`,
// closing or swiping the sheet away keeps what was there.
void SGPickColor(NSString *title, NSInteger initial, void (^picked)(NSInteger rgb));
void SGPresentColorSheet(UIViewController *content, UIColorPickerViewController *picker, void (^picked)(NSInteger rgb));
void SGChooseSheetColor(UIViewController *content, NSInteger rgb);
UIColor *SGColorRGB(NSInteger rgb);   // 0xRRGGBB, opaque
SGModRow *SGLinkRow(NSString *title, NSString *subtitle, NSString *url);
SGModRow *SGStatActionRow(NSString *title, NSString *subtitle, NSString *(^value)(void), void (^action)(void));
SGModSection *SGSection(NSString *title, NSArray<SGModRow *> *rows);
SGModSection *SGNotedSection(NSString *title, NSArray<SGModRow *> *rows, NSString *footer);
// Gives a row its leading symbol, drawn on a gray tile unless the row has a color of its own.
SGModRow *SGWithSymbol(SGModRow *row, NSString *symbol);
SGModRow *SGWithPartSymbol(SGModRow *row, NSString *symbol);
// The same on a tile of `color`, the way Settings colors the icon of each of its rows.
SGModRow *SGWithTile(SGModRow *row, NSString *symbol, UIColor *color);
// Gives the row the words the search finds it by besides its title, subtitle and the pages above it: what the
// feature is called elsewhere, separated by spaces.
SGModRow *SGSearchKeywords(SGModRow *row, NSString *keywords);
// Gives the row the name the search remembers it as when its results lead to it, for a row that has no key of its
// own: a page row, a menu or an action. It does not change with the language, and a look's own setting names the
// look in it (SGModRow.searchIdentifier).
SGModRow *SGSearchIdentified(SGModRow *row, NSString *identifier);
// A small "New" capsule after the row's title until the row is first used: a page row's page opened, a
// switch flipped, a menu's item picked, any other row tapped. From then on `identifier` reads YES in the
// dictionary under SGKeySeenNew and the mark is gone for good. A slider row shows no mark.
SGModRow *SGWithNew(SGModRow *row, NSString *identifier);
void SGMarkVisitedPageSeen(UIViewController *page);
#define SGKeySeenNew @"spotifyglass.settings.seenNew"
