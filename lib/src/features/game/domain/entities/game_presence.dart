import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

part 'game_presence.freezed.dart';

/// Who is at the table right now, as the server sees it.
///
/// A player who is offline is on a grace window: [forfeitDeadline] is when the
/// first of them loses the game for it.
@Freezed(fromJson: false, toJson: false)
abstract class GamePresence with _$GamePresence {
  const factory GamePresence({
    required String gameId,
    @Default(true) bool isWhiteOnline,
    @Default(true) bool isBlackOnline,
    DateTime? forfeitDeadline,
  }) = _GamePresence;

  const GamePresence._();

  /// Whether [side] is currently connected.
  bool isOnline(GameSide side) =>
      side == .white ? isWhiteOnline : isBlackOnline;
}
