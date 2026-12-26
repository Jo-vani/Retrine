#import "SGAutoMixPlan.h"
#import "Shared/Player/PlayerState.h"

NSString *SGAutoMixPairKey(SPTPlayerState *state);
BOOL SGAutoMixPairStored(NSString *key, SGAutoMixPair *pair);
void SGAutoMixPairSave(NSString *key, const SGAutoMixPair *pair);
BOOL SGAutoMixPlanCurrent(SPTPlayerState *state, const SGAutoMixPair *draft, SGAutoMixPlan *plan);
double SGAutoMixNextDuration(SPTPlayerState *state);
BOOL SGAutoMixPlayTransition(NSString *key, SGAutoMixPair pair);
