// AutoMix owns transition interpretation; PlayerState owns playback reports and locality.
// Lifecycle only, not a second facts API. All calls on main.
void SGAutoMixStartTransitionObserver(void);
void SGAutoMixRefreshTransition(void);
@class SPTPlayerState;
void SGAutoMixSetLocalPlan(SPTPlayerState *state, double exit, double entry, double seconds);
