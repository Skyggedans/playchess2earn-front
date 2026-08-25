import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';

part 'maintenance_status.freezed.dart';

/// Why the app is showing a wall instead of itself.
///
/// The two are different screens, not one screen with a missing field.
/// "Scheduled maintenance, back at 06:30" is a promise; a platform we simply
/// cannot reach has made no promise, and must not be dressed up as one.
enum MaintenanceKind {
  /// Nothing is wrong.
  none,

  /// The server said it is down for work, in as many words.
  scheduled,

  /// The server said nothing at all, repeatedly.
  unreachable,
}

@freezed
abstract class MaintenanceStatus with _$MaintenanceStatus {
  const factory MaintenanceStatus({
    required bool enabled,

    /// When the platform expects to be back, or null if nothing was promised.
    DateTime? backAt,

    /// Minutes until [backAt]; `0` once it has passed and the work goes on.
    int? etaMinutes,

    /// A one-line reason, when the operators wrote one.
    String? note,

    /// The viewer's own frozen game. Null for a guest, or for nobody mid-game.
    MaintenancePausedGame? pausedGame,
  }) = _MaintenanceStatus;
}

/// A live game as it stood the second the platform went offline.
@freezed
abstract class MaintenancePausedGame with _$MaintenancePausedGame {
  const factory MaintenancePausedGame({
    required String gameId,
    String? opponentNickname,
    String? fen,

    /// Full move number, for "paused at move 14".
    int? moveNumber,
    int? whiteClockSeconds,
    int? blackClockSeconds,

    /// The stake sitting in escrow, or null for a casual game.
    double? stakeUsd,

    /// Which way to orient the board.
    GameSide? viewerSide,
  }) = _MaintenancePausedGame;
}

/// What the app currently believes about the platform, and what it can say.
///
/// [status] is only ever populated for [MaintenanceKind.scheduled]: a platform
/// we cannot reach has, by definition, told us nothing.
@freezed
abstract class MaintenanceSignal with _$MaintenanceSignal {
  const MaintenanceSignal._();

  const factory MaintenanceSignal({
    @Default(MaintenanceKind.none) MaintenanceKind kind,
    MaintenanceStatus? status,
  }) = _MaintenanceSignal;

  bool get isDown => kind != MaintenanceKind.none;
}
