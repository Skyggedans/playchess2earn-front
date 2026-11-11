// The player's "Spectators can see me" default, derived from the signed-in
// user's settings. Consumer: the recording feature, whose per-game spectator
// access starts a new game from it.
export 'package:playchess2earn/src/features/settings/application/spectator_default_provider.dart'
    show isShownToSpectatorsByDefaultProvider;
// Whether a resignation and a draw offer ask before they are sent ("Confirm
// resign & draw offers"), and whether the board makes sounds ("Move sounds").
// Consumer: the game feature's controls and its sound effects.
export 'package:playchess2earn/src/features/settings/application/stake_actions_provider.dart'
    show areMoveSoundsOnProvider, areStakeActionsConfirmedProvider;
