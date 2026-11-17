/// The platform's cut of a decisive staked game the money step assumes while
/// the server's rate is loading, or when it could not be read — the server's
/// own default (`money.settlement-rake`, 0.05), in basis points.
const int defaultSettlementRakeBps = 500;

/// The stake each player puts up in the money step's worked example, in cents.
const int exampleStakeCents = 1000;

/// A rate of 1 == 10 000 basis points.
const int _bpsScale = 10000;

/// The money step's worked example: two equal stakes, the pot they make, the
/// platform's fee and what the winner is paid — every figure derived from one
/// stake and one rate, so none of them can disagree with another.
///
/// The fee is the server's arithmetic (`MoneyService`): the rate times the
/// loser's stake, rounded half-up to the cent.
class MoneyExample {
  const MoneyExample._({
    required this.stakeCents,
    required this.rakeBps,
    required this.feeCents,
  });

  /// [rakeBps] as the server sent it; none, or a value that is not a rate,
  /// falls back to [defaultSettlementRakeBps].
  factory MoneyExample.from({
    required int? rakeBps,
    int stakeCents = exampleStakeCents,
  }) {
    final bps = rakeBps != null && rakeBps >= 0 && rakeBps <= _bpsScale
        ? rakeBps
        : defaultSettlementRakeBps;

    // Integer half-up: adding half the divisor before the floor division.
    final feeCents = (stakeCents * bps + _bpsScale ~/ 2) ~/ _bpsScale;

    return MoneyExample._(
      stakeCents: stakeCents,
      rakeBps: bps,
      feeCents: feeCents,
    );
  }

  final int stakeCents;
  final int rakeBps;
  final int feeCents;

  int get potCents => stakeCents * 2;

  int get payoutCents => potCents - feeCents;
}
