import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// [next] with Full switched on when the stake went from zero to some, and off
/// when it went back to zero.
///
/// The default follows the stake only as it crosses zero: a staked game opens
/// on the record and a free one does not, and a new amount on the same side of
/// zero leaves fair play as it is.
///
/// It is a default and cannot tell a choice from one: a stake erased and typed
/// again crosses zero twice, and would undo an Off or Full the creator tapped.
/// So a caller applies it only until the creator has chosen.
Game withFairPlayDefault(Game previous, Game next) {
  final wasStaked = !previous.bet.isZero;
  final isStaked = !next.bet.isZero;

  if (wasStaked == isStaked) return next;

  return next.copyWith(recordable: isStaked);
}
