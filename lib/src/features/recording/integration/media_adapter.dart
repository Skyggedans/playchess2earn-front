// The recording feature's media state, exposed for cross-feature composition.
// Consumer: game (the info bar's Hide/Show, which hides the feeds on this
// screen only, and the game page, which keeps the hidden feeds and the muted
// players up while its layout swaps subtrees).
export 'package:playchess2earn/src/features/recording/application/peer_voice.dart'
    show MutedPlayers, mutedPlayersProvider;
export 'package:playchess2earn/src/features/recording/application/video_hidden.dart'
    show VideoHidden, videoHiddenProvider;
