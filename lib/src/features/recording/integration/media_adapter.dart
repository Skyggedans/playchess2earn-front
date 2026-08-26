// The recording feature's media state, exposed for cross-feature composition.
// Consumer: game (the waiting room's readiness checklist and its self-preview).
export 'package:playchess2earn/src/features/recording/application/media_readiness.dart'
    show MediaReadinessNotifier, mediaReadinessProvider, useMediaReadiness;
export 'package:playchess2earn/src/features/recording/domain/entities/media_readiness.dart'
    show MediaPermission, MediaReadiness;
