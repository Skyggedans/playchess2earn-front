import 'package:freezed_annotation/freezed_annotation.dart';

part 'dispute.freezed.dart';

/// A player's claim that a game was settled against them wrongly.
///
/// Filed from the result card, and from nowhere else so far: the case it exists
/// for is a forfeit, where a player lost a stake to their own network and the
/// screen otherwise ends in a wall.
@freezed
abstract class Dispute with _$Dispute {
  const factory Dispute({required String gameId, required String reason}) =
      _Dispute;
}
