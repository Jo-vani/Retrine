// What Retrine DJ learned, kept and at hand: the history file (SGDJNotebook.h), read once in the background when the DJ is first needed, and what is made of
// it (SGDJTaste.h). Stays on the phone unless the listener chooses a backup folder. Main queue.
//
// Each account of Spotify's has its own, under the part of its hash that SGDJAccount gives. While none is known nothing is learned or kept.
#import <UIKit/UIKit.h>
#import "SGDJTaste.h"

#define SGKeyVitrineDJLearns @"spotifyglass.vitrineDJ.learns"   // on until switched off

void SGDJLearningBegin(void (^ready)(void));   // `ready` may be nil, and runs at once when the account's file was read
void SGDJLearningTurns(void);                  // another account may be signed in, or none
SGDJTaste *SGDJTasteNow(void);                 // nil until the file was read
NSString *SGDJOutput(void);                    // where the sound goes, as AVAudioSession's port type
BOOL SGDJLearnsNow(void);                      // the switch is on, an account is known, and it is no night of "Not me tonight"
// May be captured on a player callback thread. Forget everything and a new account scope retire pending saves and feedback.
uint64_t SGDJLearningGeneration(void);
BOOL SGDJLearningCurrent(uint64_t generation);
typedef void (^SGDJCommitSave)(dispatch_block_t changes);
void SGDJLearnInTurn(uint64_t generation, void (^prepare)(SGDJCommitSave commit));
// Writes it down and learns from it, unless the switch is off.
void SGDJLearn(SGDJNote *note);
NSDictionary<NSString *, NSDictionary *> *SGDJTold(void);   // as SGDJToldAlso has it
void SGDJTell(NSString *subject, NSString *name, SGDJWord word);
@class SGDJFound;
typedef void (^SGDJArtistReply)(NSData *answer);
SGDJArtistReply SGDJArtistFeedback(SGDJWord word, void (^done)(BOOL answered, SGDJFound *artist));
void SGDJForget(NSString *subject);            // what was learned and what was said
// That the song was hidden or refused, with all that this taught. `done` runs when the DJ can pick it again.
void SGDJTakeBack(NSString *song, void (^done)(void));
void SGDJForgetAll(void);
void SGDJLearningFlush(void);
extern NSNotificationName const SGDJLearningChanged;
void SGDJLearningSnapshot(void (^done)(NSDictionary *memory));
void SGDJLearningMerge(NSDictionary *memory, void (^done)(BOOL restored));

// The active account's learning and playback history, empty while none is known.
NSDictionary<NSString *, id> *SGDJOwn(void);
void SGDJKeepOwn(NSDictionary<NSString *, id> *changes);   // NSNull takes a key out
NSDictionary *SGDJRequestToResume(double now);

// Private preference storage (VitrineDJ.x).
NSDictionary *SGDJStored(void);
void SGDJStore(NSDictionary *memory, BOOL reconsider);

// The page of it (SGDJLearnedPage.m).
UIViewController *SGDJLearnedPage(void);
