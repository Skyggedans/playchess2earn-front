import 'dart:async';

import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';

/// Both halves of the matchmaking repository for a player who is not searching
/// yet. Every search starts, on the terms of the draft it was given, and the
/// screen it declared is recorded.
class FakeMatchmakingRepository
    implements MatchmakingRepository, MatchmakingUpdatesRepository {
  final _pushes = StreamController<MatchmakingState>.broadcast();

  /// The screen each search declared, in the order they were started.
  final List<bool?> started = [];

  @override
  Future<MatchmakingState> current() async => MatchmakingState.idle;

  @override
  Future<MatchmakingState> startSearch(
    Game draft, {
    bool? screenCapable,
  }) async {
    started.add(screenCapable);

    return MatchmakingState(
      phase: .searching,
      criteria: MatchmakingCriteria(
        bet: draft.bet,
        variant: draft.variant,
        timeLimit: draft.timeLimit,
        side: draft.side,
        time: draft.time,
        timeIncrement: draft.timeIncrement,
        recordable: draft.recordable,
      ),
      pool: const MatchmakingPoolStats(searching: 1),
    );
  }

  @override
  Stream<MatchmakingState> watchState(int userId) => _pushes.stream;

  @override
  Future<MatchmakingState> cancelSearch() async => MatchmakingState.idle;

  @override
  Future<MatchmakingState> accept(String pairingId) async =>
      MatchmakingState.idle;

  @override
  Future<MatchmakingState> decline(String pairingId) async =>
      MatchmakingState.idle;
}
