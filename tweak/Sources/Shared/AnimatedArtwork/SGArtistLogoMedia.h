#import <UIKit/UIKit.h>

UIImage *SGArtistLogoFromFanart(NSData *png);

// Synchronous: call inside the provider's file-representation callback. The caller
// owns the returned temporary copy and removes it after normalization completes.
NSURL *SGArtistLogoCopyProviderFile(NSURL *source, NSProgress *progress, NSError **error);
// Blocks on the Files provider; call off the main thread.
NSURL *SGArtistLogoCopyScopedFile(NSURL *source, NSProgress *progress, NSError **error);

// Keep the input stable through completion. Completion runs on the serial decoder
// queue. The rect is in upright, top-left-origin master coordinates, normalized to 1.
void SGArtistLogoNormalize(NSURL *source, NSProgress *progress,
                          void (^done)(NSData *png, CGRect trimRect, NSError *error));
void SGArtistLogoPerformMedia(dispatch_block_t work);
// Media queue only. Consumes and closes fd. When supplied, expected must match the disk bytes.
UIImage *SGArtistLogoReadMaster(int fd, NSData *expected, NSError **error);
CGRect SGArtistLogoMeasureInk(UIImage *image);
// Media queue only. Leaves the master and its ink bounds intact on failure.
UIImage *SGArtistLogoForeground(UIImage *master, CGRect *ink);
// Main queue. Cancelling the returned selection suppresses even a queued completion.
NSProgress *SGArtistLogoPreviewForeground(UIImage *master, CGRect ink, void (^done)(UIImage *, CGRect));
