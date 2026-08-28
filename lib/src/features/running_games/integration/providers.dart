// Public running-games providers exposed for cross-feature composition.
// Consumer: the tournament lobby's "Live translations" panel, which shows the
// same platform-wide live boards and the same board count as the Watch hub.
// Both frames are public STOMP topics, so a guest sees the panel too.
export 'package:playchess2earn/src/features/running_games/application/providers.dart'
    show liveGamesProvider, watchPulseProvider;
export 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart'
    show WatchPulse;
