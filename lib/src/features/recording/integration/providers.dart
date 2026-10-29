// The recording feature's capture grant, exposed for cross-feature composition.
// Consumers: every surface that seats a player at a Full table asks through
// it, the waiting room reads it, and the shell says why a table was withdrawn;
// bootstrap keeps it listened for the whole session. The game page reads what
// a player of a Full game is not sharing, for its lapse banner, and whether
// spectators may see a player in a game, which that player flips during it.
export 'package:playchess2earn/src/features/recording/application/capture_grant.dart'
    show
        CaptureGrantNotifier,
        CaptureSeatRefused,
        CaptureSeated,
        CaptureSeating,
        captureGrantProvider,
        captureWithdrawnProvider;
export 'package:playchess2earn/src/features/recording/application/missing_capture.dart'
    show MissingCapture, missingCaptureProvider;
export 'package:playchess2earn/src/features/recording/application/providers.dart'
    show isScreenCaptureSupportedProvider;
export 'package:playchess2earn/src/features/recording/application/spectator_access.dart'
    show SpectatorAccess, spectatorAccessProvider;
export 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart'
    show
        CaptureGrant,
        CaptureGrantOutcome,
        CaptureGranted,
        CaptureRefusal,
        CaptureRefused,
        CaptureSeat,
        CaptureSource,
        CaptureWithdrawal,
        PendingCaptureSeat,
        SearchingCaptureSeat,
        SeatedCaptureSeat,
        WaitingCaptureSeat;
