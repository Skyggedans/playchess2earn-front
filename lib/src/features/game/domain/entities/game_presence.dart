import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

part 'game_presence.freezed.dart';

/// Who is at the table right now, as the server sees it.
///
/// A player who is offline is on a grace window: [forfeitDeadline] is when the
/// first of them loses the game for it.
///
/// In a Full game, [whiteCaptureDeadline] and [blackCaptureDeadline] are a
/// second, independent clock: when that side loses for a required capture
/// (camera, microphone or screen) left down (GR-PRES-17). The server never
/// runs one while that side's disconnect window runs.
@Freezed(fromJson: false, toJson: false)
abstract class GamePresence with _$GamePresence {
  const factory GamePresence({
    required String gameId,
    @Default(true) bool isWhiteOnline,
    @Default(true) bool isBlackOnline,
    DateTime? forfeitDeadline,
    DateTime? whiteCaptureDeadline,
    DateTime? blackCaptureDeadline,
  }) = _GamePresence;

  const GamePresence._();

  /// Whether [side] is currently connected.
  bool isOnline(GameSide side) =>
      side == .white ? isWhiteOnline : isBlackOnline;

  /// When [side] forfeits for a lapsed capture (GR-PRES-17); null when none
  /// runs.
  DateTime? captureDeadline(GameSide side) =>
      side == .white ? whiteCaptureDeadline : blackCaptureDeadline;
}
