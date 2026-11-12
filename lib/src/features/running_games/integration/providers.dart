// Public running-games providers exposed for cross-feature composition.
// Consumer: the tournament lobby's "Live translations" panel, which shows the
// same platform-wide live boards and the same board count as the Watch hub.
// Both frames are public STOMP topics, so a guest sees the panel too.
// Consumer: the tournament page's featured board, which keeps one arena board
// current move by move off the game's own public topic.
// Consumer: the landing's hero and demo stand, which put a real ongoing money
// game in front of a visitor instead of a scripted animation.
export 'package:playchess2earn/src/features/running_games/application/providers.dart'
    show liveGameStateProvider, liveGamesProvider, watchPulseProvider;
export 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart'
    show WatchPulse;
