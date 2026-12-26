#import "BarSwipe.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Shared/AnimatedArtwork/SGAlbumCovers.h"
#import "Shared/Player/PlayerState.h"

@implementation SGRBarSwipe (NativeArtwork)
- (SGRBarCoverOwnership)ownershipOf:(UIImageView *)host forTrack:(SPTPlayerTrack *)track {
    if ([host conformsToProtocol:@protocol(SGAlbumCoverPresentation)]) {
        NSString *owner = nil;
        UIImage *current = SGRNowPlayingArtwork(&owner, NULL);
        return current && current == host.image && [owner isEqual:SGURIString(track.URI)]
            ? SGRBarCoverOwned : SGRBarCoverMismatch;
    }
    NSString *digest = SGAlbumCoverDigest(host.image);
    NSArray *keys = digest ? SGAlbumCoverMetadataKeys(track.metadata) : nil;
    if ([keys containsObject:digest] ||
        SGAlbumCoverShowsSelection(host, [track.URI description], SGTrackAlbumURI(track))) return SGRBarCoverOwned;
    if (!digest) return SGRBarCoverUntagged;
    return keys.count ? SGRBarCoverMismatch : SGRBarCoverAwaitingKeys;
}
@end
