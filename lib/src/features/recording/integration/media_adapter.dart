// The recording feature's media state, exposed for cross-feature composition.
// Consumer: game (the waiting room's readiness checklist and its self-preview;
// the info bar's Hide/Show, which hides the feeds on this screen only).
export 'package:playchess2earn/src/features/recording/application/media_readiness.dart'
    show MediaReadinessNotifier, mediaReadinessProvider, useMediaReadiness;
export 'package:playchess2earn/src/features/recording/application/peer_voice.dart'
    show MutedPlayers, mutedPlayersProvider;
export 'package:playchess2earn/src/features/recording/application/video_hidden.dart'
    show VideoHidden, videoHiddenProvider;
export 'package:playchess2earn/src/features/recording/domain/entities/media_readiness.dart'
    show MediaPermission, MediaReadiness;
