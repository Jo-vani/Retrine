// Portions adapted from SpyGdev/Clover, commit c259ed9d9b3ccd7a41011f5e074bc5ec5693838c (GPL-3.0).
// Workshop JSON packages (manifest and generated MSL) and standalone .metal files.
// The renderer receives host-independent frames and line geometry from the live view.
//
// A standalone .metal file is a player shader; a sidecar
// .json next to it names it and picks the spot:
//
//     { "name": "Aurora", "kind": "player" | "tabbar" | "lyrics" | "lock_screen",
//       "params": [ { "id": "backdrop", "label": "Print strength", "type": "float",
//                     "min": 0, "max": 1, "default": 0.6, "step": 0.05 } ] }
//
// Subfolders Player/, TabBar/, Lyrics/ and LockScreen/ pick the spot without a sidecar.
#import <UIKit/UIKit.h>

// The master switch and one key per spot, holding the picked shader's identifier ("off" when unset).
#define SGKeyShaderPort       @"spotifyglass.shaderport"
#define SGKeyShaderPortPlayer @"spotifyglass.shaderport.player"
#define SGKeyShaderPortTabBar @"spotifyglass.shaderport.tabbar"
#define SGKeyShaderPortLyrics @"spotifyglass.shaderport.lyrics"
#define SGKeyShaderPortLockScreen @"spotifyglass.shaderport.lockscreen"
#define SGKeyShaderPortHDR @"spotifyglass.shaderport.hdr"
#define SGKeyShaderPortAmbience @"spotifyglass.shaderport.ambience"
#define SGKeyShaderPortHeatOverride @"spotifyglass.shaderport.heatOverride"
#define SGKeyShaderPortCardTrace @"spotifyglass.shaderport.cardTrace"

typedef NS_ENUM(NSInteger, SGShaderPortSpot) {
    SGShaderPortSpotPlayer = 0,
    SGShaderPortSpotTabBar = 1,
    SGShaderPortSpotLyrics = 2,
    SGShaderPortSpotLockScreen = 3,
};

typedef NS_OPTIONS(NSUInteger, SGPortPlates) {
    SGPlateBehind = 1, SGPlateGlass = 2, SGPlateFront = 4
};

@class SGModSection, SGModRow;
SGModRow *SGShaderPortBarRow(void);
#define SGCloverSymbol @"suit.club.fill"
UIImage *SGCloverTile(void);
NSArray<SGModSection *> *SGShaderPortSections(void);
extern NSNotificationName const SGShaderPortDidChangeNotification;
extern NSNotificationName const SGShaderPortPaletteReadyNotification;
void SGShaderPortChanged(void);

// One declared parameter of one shader, straight out of the sidecar's schema.
@interface SGPortShaderParam : NSObject
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *label;
@property (nonatomic) float minimum, maximum, value, initial, step;
@property (nonatomic) NSUInteger slot;
@property (nonatomic) BOOL color, toggle;
@property (nonatomic, copy) NSString *preference;
@property (nonatomic, copy) NSArray<NSString *> *options;   // set: the values are the index
@end

// One imported shader file, as the library holds it.
@interface SGPortShader : NSObject
@property (nonatomic, copy) NSString *identifier;   // package id, or standalone file stem
@property (nonatomic, copy) NSString *name;         // shown in the pickers
@property (nonatomic) SGShaderPortSpot spot;
@property (nonatomic) SGPortPlates plates;
@property (nonatomic) BOOL usesPress;
@property (nonatomic, copy) NSString *source;       // the MSL text, read whole
@property (nonatomic, copy) NSArray<SGPortShaderParam *> *params;
@property (nonatomic, copy) NSDictionary *manifest;
@property (nonatomic, copy) NSDictionary *lockStyle;
@property (nonatomic) BOOL builtInPrism;
@property (nonatomic) BOOL bundledLyricVisualiser, bundledTabEffect;
@property (nonatomic, readonly) BOOL pairedBar;
@property (nonatomic, readonly) BOOL usesSceneVideo;
@property (nonatomic) BOOL workshop;
@property (nonatomic, copy) NSDictionary<NSNumber *, NSURL *> *imageFiles;
@property (nonatomic) BOOL linePass, backgroundPass;
@property (nonatomic, readonly) BOOL drawsBackground;
@property (nonatomic) float fps, scale, backgroundScale;
@property (atomic, copy) NSString *problem;      // nil while the file is whole
@property (nonatomic, copy) NSString *clipStatus;   // Lock Screen picker, main thread only
@end

// What the higher look hands the engine: the accent and the cover, refreshed as they change.
// A registry the layer rules allow: declared here, filled from Redesigned/ShaderPort.
@class SPTPlayerTrack;
@interface SGShaderPortFeed : NSObject
@property (nonatomic, strong) UIColor *accent;      // nil: the engine's neutral
@property (nonatomic, strong) UIColor *color0, *color1, *color2;
@property (nonatomic, strong) UIColor *barPrimary, *barSecondary;
@property (nonatomic, strong) UIImage *artwork;
@property (nonatomic, copy) NSString *trackURI;
@property (nonatomic, copy) NSString *artworkID;
@property (nonatomic, copy) NSArray<NSString *> *labels;
+ (NSArray<NSString *> *)labelsForTrack:(SPTPlayerTrack *)track;
- (SGShaderPortFeed *)movieSnapshotForURI:(NSString *)uri labels:(NSArray<NSString *> *)labels
                                replacing:(SGShaderPortFeed *)previous;
@end

BOOL SGShaderPortOn(void);
NSURL *SGPortSceneVideoURL(SGPortShader *shader);
void SGPortChooseSceneVideo(SGPortShader *shader);
void SGPortRemoveSceneVideo(SGPortShader *shader);
extern NSNotificationName const SGPortSceneVideoChanged;
SGPortShader *SGShaderPortTabAmbience(void);
SGPortShader *SGShaderPortLockPick(void);
BOOL SGShaderPortNeedsLockLyrics(void);
void SGShaderPortSetPick(SGShaderPortSpot spot, NSString *identifier);

// The folder the files import into, created on first scan.
NSString *SGShaderPortImportDir(void);
NSString *SGShaderPortFileName(SGPortShader *shader, NSString *original);
NSString *SGShaderPortLogName(SGPortShader *shader);
NSUInteger SGShaderPortImports(void);
NSArray<NSURL *> *SGShaderPortFontFolders(void);
NSArray<NSURL *> *SGShaderPortFontFiles(void);
// Built-ins are always available. Cold reads start a scan; the completed snapshot is announced on main.
NSArray<SGPortShader *> *SGShaderPortLibrary(void);
BOOL SGShaderPortLibraryLoading(void);
void SGShaderPortWhenReady(dispatch_block_t ready);
void SGShaderPortReloadLibrary(void);
SGPortShader *SGShaderPortRead(NSURL *url, SGShaderPortSpot folderSpot);
#define SGPortBarPackages @"TabBarPackages"
#define SGPortBarMetal @"TabBarMetal"
void SGShaderPortImport(BOOL forBar, dispatch_block_t refreshed);
// The library of one spot, in file-name order.
NSArray<SGPortShader *> *SGShaderPortShadersForSpot(SGShaderPortSpot spot);
// The picked shader of a spot, nil for off, pending, broken or gone.
SGPortShader *SGShaderPortPick(SGShaderPortSpot spot);
NSString *SGShaderPortPickIdentifier(SGShaderPortSpot spot);
NSString *SGShaderPortPickName(SGShaderPortSpot spot);

// Each host owns its own view. Layout and preference changes are handled on main.
void SGShaderPortAttach(UIView *host, SGShaderPortSpot spot, BOOL onTop);
BOOL SGShaderPortReplacesCover(UIView *host);
// Main only, after the first completed frame. Video consumers still need the player's clip.
typedef NS_ENUM(NSInteger, SGShaderPortCoverage) {
    SGShaderPortUncovered, SGShaderPortFieldOnly, SGShaderPortFieldAndCover, SGShaderPortVideo
};
extern NSNotificationName const SGShaderPortMotionChanged;
SGShaderPortCoverage SGShaderPortFieldCoverage(UIView *field);
SGShaderPortFeed *SGShaderPortCurrentFeed(void);
// Called on main. A clip is rendered only in the foreground, then reused by MediaPlayer.
void SGShaderPortLockClip(SGPortShader *shader, SGShaderPortFeed *feed, BOOL allowRender, void (^done)(NSURL *file));
void SGShaderPortCancelLockClip(void);
