import 'package:playchess2earn/src/features/running_games/data/datasources/running_games_realtime_datasource.dart';
import 'package:playchess2earn/src/features/running_games/data/repositories/running_games_repository_impl.dart';
import 'package:playchess2earn/src/features/running_games/domain/repositories/running_games_repository.dart';
import 'package:playchess2earn/src/features/running_games/domain/usecases/watch_running_games_for_user_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
RunningGamesRepository runningGamesRepository(Ref ref) {
  return RunningGamesRepositoryImpl(
    dataSourceFor: (userId) => RunningGamesRealtimeDataSource(
      ref.watch(authorizedStompChannelProvider('/user/$userId/running')),
    ),
  );
}

@riverpod
WatchRunningGamesForUserUseCase watchRunningGamesForUserUseCase(Ref ref) {
  return WatchRunningGamesForUserUseCase(
    runningGamesRepository: ref.watch(runningGamesRepositoryProvider),
  );
}
