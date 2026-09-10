import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/matchmaking_phase.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

part 'matchmaking.freezed.dart';

/// The terms a search runs on — the same ones the create-game form composes.
@Freezed(fromJson: false, toJson: false)
abstract class MatchmakingCriteria with _$MatchmakingCriteria {
  const factory MatchmakingCriteria({
    required Money bet,
    required GameVariant variant,
    required GameTimeLimit timeLimit,
    required GameSideSelection side,
    required Duration time,
    required Duration timeIncrement,
    required bool recordable,
  }) = _MatchmakingCriteria;
}

/// An opponent the engine found, waiting on both confirmations.
@Freezed(fromJson: false, toJson: false)
abstract class MatchmakingPairing with _$MatchmakingPairing {
  const factory MatchmakingPairing({
    required String id,
    required User opponent,
    required int opponentRating,
    required int yourRating,
    required Money bet,

    /// What the winner takes — the pot less the house cut, so the screen never
    /// promises a number the settlement will not pay.
    required Money payout,

    /// When the offer lapses. The server's clock, not the client's: both
    /// players must count down to the same instant.
    required DateTime expiresAt,
    required bool youAccepted,
    required bool opponentAccepted,

    /// How long the offer stands. The bar empties over exactly this, so
    /// retuning it on the server no longer leaves the bar starting part-full.
    Duration? window,
  }) = _MatchmakingPairing;
}

/// How busy the pool is, for the line under the spinner.
@Freezed(fromJson: false, toJson: false)
abstract class MatchmakingPoolStats with _$MatchmakingPoolStats {
  const factory MatchmakingPoolStats({
    required int searching,

    /// Null until the pool has actually paired someone — the screen then omits
    /// the figure rather than inventing one.
    Duration? averageWait,
  }) = _MatchmakingPoolStats;
}

/// The player's whole pre-game state. One object drives all three screens.
@Freezed(fromJson: false, toJson: false)
abstract class MatchmakingState with _$MatchmakingState {
  const factory MatchmakingState({
    required MatchmakingPhase phase,
    MatchmakingCriteria? criteria,
    MatchmakingPairing? pairing,

    /// Set only on [MatchmakingPhase.matched] — the game to open.
    String? gameId,
    MatchmakingPoolStats? pool,
  }) = _MatchmakingState;

  static const MatchmakingState idle = MatchmakingState(phase: .idle);
}
