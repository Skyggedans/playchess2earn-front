import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/data/datasources/live_game_realtime_datasource.dart';
import 'package:playchess2earn/src/features/running_games/data/datasources/running_games_realtime_datasource.dart';
import 'package:playchess2earn/src/features/running_games/data/datasources/watch_pulse_realtime_datasource.dart';
import 'package:playchess2earn/src/features/running_games/data/repositories/running_games_repository_impl.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';
import 'package:playchess2earn/src/features/running_games/domain/repositories/running_games_repository.dart';
import 'package:playchess2earn/src/features/running_games/domain/usecases/watch_live_game_use_case.dart';
import 'package:playchess2earn/src/features/running_games/domain/usecases/watch_live_games_use_case.dart';
import 'package:playchess2earn/src/features/running_games/domain/usecases/watch_pulse_use_case.dart';
import 'package:playchess2earn/src/features/running_games/domain/usecases/watch_running_games_for_user_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
RunningGamesRepository runningGamesRepository(Ref ref) {
  return RunningGamesRepositoryImpl(
    dataSourceFor: (userId) => RunningGamesRealtimeDataSource(
      ref.watch(authorizedStompChannelProvider('/topic/user/$userId/running')),
    ),
    // The live topics are public — no token, anonymous-friendly.
    liveDataSource: () => RunningGamesRealtimeDataSource(
      ref.watch(stompChannelProvider('/topic/games/live')),
    ),
    // `key` gives the live cards their own STOMP subscription: the game page
    // follows the same destination and relies on the per-SUBSCRIBE state
    // snapshot, so the two must not share a channel.
    liveGameDataSourceFor: (gameId) => LiveGameRealtimeDataSource(
      ref.watch(stompChannelProvider('/topic/game/$gameId', key: 'live')),
    ),
    // Under the live-games prefix, so it is anonymous-friendly for the same
    // reason the snapshot is.
    pulseDataSource: () => WatchPulseRealtimeDataSource(
      ref.watch(stompChannelProvider('/topic/games/live/pulse')),
    ),
  );
}

@riverpod
WatchRunningGamesForUserUseCase watchRunningGamesForUserUseCase(Ref ref) {
  return WatchRunningGamesForUserUseCase(
    runningGamesRepository: ref.watch(runningGamesRepositoryProvider),
  );
}

@riverpod
WatchLiveGamesUseCase watchLiveGamesUseCase(Ref ref) {
  return WatchLiveGamesUseCase(
    repository: ref.watch(runningGamesRepositoryProvider),
  );
}

@riverpod
WatchLiveGameUseCase watchLiveGameUseCase(Ref ref) {
  return WatchLiveGameUseCase(
    repository: ref.watch(runningGamesRepositoryProvider),
  );
}

/// The backend's periodic top-running-games snapshot (`/topic/games/live`).
@riverpod
Stream<IList<GameState>> liveGames(Ref ref) {
  return ref.watch(watchLiveGamesUseCaseProvider).call();
}

@riverpod
WatchPulseUseCase watchPulseUseCase(Ref ref) {
  return WatchPulseUseCase(
    repository: ref.watch(runningGamesRepositoryProvider),
  );
}

/// The Watch hub masthead's totals: how many boards are live platform-wide, and
/// how many people are watching the published ones.
@riverpod
Stream<WatchPulse> watchPulse(Ref ref) {
  return ref.watch(watchPulseUseCaseProvider).call();
}

/// Realtime state of one public game, for keeping a visible live card fresh
/// between snapshots.
@riverpod
Stream<GameState> liveGameState(Ref ref, String gameId) {
  return ref.watch(watchLiveGameUseCaseProvider).call(gameId: gameId);
}
