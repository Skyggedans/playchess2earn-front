import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/data/api/bot_game_api.dart';
import 'package:playchess2earn/src/features/matchmaking/data/api/matchmaking_api.dart';
import 'package:playchess2earn/src/features/matchmaking/data/datasources/bot_game_remote_datasource.dart';
import 'package:playchess2earn/src/features/matchmaking/data/datasources/matchmaking_realtime_datasource.dart';
import 'package:playchess2earn/src/features/matchmaking/data/datasources/matchmaking_remote_datasource.dart';
import 'package:playchess2earn/src/features/matchmaking/data/repositories/bot_game_repository_impl.dart';
import 'package:playchess2earn/src/features/matchmaking/data/repositories/matchmaking_repository_impl.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/bot_game_terms.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/bot_game_repository.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/usecases/accept_match_use_case.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/usecases/cancel_matchmaking_use_case.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/usecases/decline_match_use_case.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/usecases/get_matchmaking_state_use_case.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/usecases/start_bot_game_use_case.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/usecases/start_matchmaking_use_case.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/usecases/watch_matchmaking_use_case.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// Owns the REST [CancelToken] and depends only on the (stable) authorized Dio —
/// deliberately NOT on the STOMP channel, so a websocket reconnect cannot tear
/// down an in-flight accept. Same split the lobby makes.
@riverpod
MatchmakingRepository matchmakingRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return MatchmakingRepositoryImpl(
    remoteDataSource: MatchmakingRemoteDataSource(
      MatchmakingApi(
        ref.read(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
      cancelToken: cancelToken,
    ),
  );
}

/// Realtime half: watches the STOMP channel, so it rebuilds on reconnect and its
/// consumers re-subscribe to the fresh channel.
@riverpod
MatchmakingUpdatesRepository matchmakingUpdatesRepository(Ref ref) =>
    MatchmakingUpdatesRepositoryImpl(
      updatesDataSource: (userId) => MatchmakingRealtimeDataSource(
        ref.watch(
          authorizedStompChannelProvider('/topic/user/$userId/matchmaking'),
        ),
      ),
    );

/// Games against the computer (EG-883), on the authorized Dio like the
/// search. No cancel token: starting a game must complete even when the page
/// that asked is gone.
@riverpod
BotGameRepository botGameRepository(Ref ref) => BotGameRepositoryImpl(
  remoteDataSource: BotGameRemoteDataSource(
    BotGameApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
  ),
);

@riverpod
StartBotGameUseCase startBotGameUseCase(Ref ref) =>
    StartBotGameUseCase(repository: ref.watch(botGameRepositoryProvider));

@riverpod
GetMatchmakingStateUseCase getMatchmakingStateUseCase(Ref ref) =>
    GetMatchmakingStateUseCase(
      repository: ref.watch(matchmakingRepositoryProvider),
    );

@riverpod
StartMatchmakingUseCase startMatchmakingUseCase(Ref ref) =>
    StartMatchmakingUseCase(
      repository: ref.watch(matchmakingRepositoryProvider),
    );

@riverpod
CancelMatchmakingUseCase cancelMatchmakingUseCase(Ref ref) =>
    CancelMatchmakingUseCase(
      repository: ref.watch(matchmakingRepositoryProvider),
    );

@riverpod
AcceptMatchUseCase acceptMatchUseCase(Ref ref) =>
    AcceptMatchUseCase(repository: ref.watch(matchmakingRepositoryProvider));

@riverpod
DeclineMatchUseCase declineMatchUseCase(Ref ref) =>
    DeclineMatchUseCase(repository: ref.watch(matchmakingRepositoryProvider));

@riverpod
WatchMatchmakingUseCase watchMatchmakingUseCase(Ref ref) =>
    WatchMatchmakingUseCase(
      repository: ref.watch(matchmakingUpdatesRepositoryProvider),
    );

/// The pre-game state machine.
///
/// Seeded from the server rather than from whatever the client last did, so a
/// reload lands back in the search it left; after that the push channel is the
/// source of truth, because every interesting transition — an offer arriving,
/// the opponent confirming, the game starting — is caused by the other player.
///
/// Actions still write their own REST response straight into the state: the
/// player who pressed the button should not watch a spinner until the push
/// catches up.
///
/// Both halves are watched for as long as the controller lives. Read, each was
/// an autoDispose provider nobody listened to, torn down a frame later: the
/// REST repository's dispose cancelled the in-flight `GET /matchmaking`, which
/// was retried and cancelled again, leaving the page on its spinner; and the
/// push half's closed the player's channel, so an offer the other player's
/// arrival made never reached the searcher (EG-764). Watching the push half
/// also rebuilds the controller onto a fresh channel when the socket is
/// rebuilt, and the rebuild asks the server where the player stands again.
@riverpod
class MatchmakingController extends _$MatchmakingController {
  /// Enters the queue on the terms of [draft].
  ///
  /// Unlike [accept] and [decline], a failure here is published to [state]:
  /// there is no live offer to protect, and a player whose search never started
  /// is owed the failure rather than a spinner that never resolves.
  ///
  /// [screenCapable] is the searcher's declaration for a recorded search; null
  /// for an unrecorded one.
  ///
  /// Completes with whether the search started, so a caller holding something
  /// for it — a recorded search's capture — knows whether to keep it.
  Future<bool> start(Game draft, {bool? screenCapable}) async {
    try {
      final next = await ref
          .read(startMatchmakingUseCaseProvider)
          .call(draft, screenCapable: screenCapable);

      _publish(AsyncData(next));

      return true;
    } catch (error, stackTrace) {
      _publish(AsyncError(error, stackTrace));

      return false;
    }
  }

  /// Leaves the queue, or withdraws from an offer on the table.
  Future<MatchmakingState> cancel() =>
      _run(() => ref.read(cancelMatchmakingUseCaseProvider).call());

  /// Confirms the stake — this is where the escrow is taken.
  Future<MatchmakingState> accept(String pairingId) => _run(
    () => ref.read(acceptMatchUseCaseProvider).call(pairingId: pairingId),
  );

  Future<MatchmakingState> decline(String pairingId) => _run(
    () => ref.read(declineMatchUseCaseProvider).call(pairingId: pairingId),
  );

  /// Starts a game against the computer on [terms] — offered once a free
  /// search has found nobody (EG-883) — and completes with its id. Leaves
  /// [state] alone: the search is already over, and the caller opens the
  /// game.
  Future<String> playComputer(BotGameTerms terms) =>
      ref.read(startBotGameUseCaseProvider).call(terms);

  /// Runs an action and publishes its result. A failure is surfaced to the
  /// caller rather than pushed into [state]: the flow is still whatever the
  /// server last said it was, and replacing a live offer with an error screen
  /// would lose the countdown the player is racing.
  Future<MatchmakingState> _run(
    Future<MatchmakingState> Function() action,
  ) async {
    final next = await action();

    _publish(AsyncData(next));

    return next;
  }

  /// Publishes [next] unless the screen that asked for it is already gone.
  ///
  /// Every action here outlives its caller in the ordinary case — a confirmed
  /// match navigates away, a failure tears the page down — and this provider is
  /// disposed with the last watcher. Writing state afterwards throws.
  void _publish(AsyncValue<MatchmakingState> next) {
    if (!ref.mounted) return;

    state = next;
  }

  @override
  Stream<MatchmakingState> build() async* {
    final user = await ref.watch(currentUserProvider.future);
    final userId = user?.id;

    // Anonymous visitors have no queue and must not subscribe to a per-user
    // topic; the screen sends them to sign-in.
    if (userId == null) {
      yield MatchmakingState.idle;

      return;
    }

    final current = ref.watch(getMatchmakingStateUseCaseProvider);
    final updates = ref.watch(watchMatchmakingUseCaseProvider);

    yield await current.call();

    yield* updates.call(userId: userId);
  }
}
