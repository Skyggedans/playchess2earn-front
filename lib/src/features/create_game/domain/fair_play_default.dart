import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// [next] with Full switched on when the stake went from zero to some, and off
/// when it went back to zero.
///
/// The default follows the stake only as it crosses zero: a staked game opens
/// on the record and a free one does not, but a choice the creator made at a
/// stake survives typing a new amount.
Game withFairPlayDefault(Game previous, Game next) {
  final wasStaked = !previous.bet.isZero;
  final isStaked = !next.bet.isZero;

  if (wasStaked == isStaked) return next;

  return next.copyWith(recordable: isStaked);
}
