import 'dart:math';

import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';

/// How high a boost aims. The lobby is ranked by commission descending, so
/// "higher" always means "outbid whoever holds that place".
enum BoostTier { surface, front, spotlight }

/// A priced boost option. [cost] is the amount to ADD to the game's standing
/// commission — the same number the backend reserves and adds.
///
/// [headroom] is the slack above the target's bid that [cost] buys; it is zero
/// for the tiers that only just clear the target. An unavailable quote carries
/// no meaningful [cost]: either the game already sits at or above
/// [targetPosition], or the row holding that place is not on the current page
/// and cannot be priced honestly.
typedef BoostQuote = ({
  BoostTier tier,
  int targetPosition,
  double cost,
  double headroom,
  bool isAvailable,
});

/// The smallest bid increment, and the granularity every quote rounds up to.
const _step = 1.0;

/// What [BoostTier.spotlight] buys on top of simply reaching the top: the bid
/// another player must beat before they can displace you.
const _spotlightHeadroom = 10.0;

int _targetPositionOf(BoostTier tier) => switch (tier) {
  .surface => 3,
  .front => 1,
  .spotlight => 1,
};

/// Prices every tier for [mine] against [rows].
///
/// [rows] must be the WHOLE current page in backend order, not the chip-filtered
/// subset the board renders: the ranking a boost moves within is the real
/// waiting list, so pricing against a filtered view would quote the wrong bid.
List<BoostQuote> boostQuotes({
  required List<LobbyRow> rows,
  required LobbyRow mine,
}) {
  final quotes = BoostTier.values
      .map((tier) => _quote(rows: rows, mine: mine, tier: tier))
      .toList();

  // A weaker tier that costs as much as the stronger one above it is noise —
  // in a lobby where nobody has bid yet, one dollar reaches #3 and #1 alike.
  return quotes.indexed.map((entry) {
    final (index, quote) = entry;

    if (index + 1 >= quotes.length || !quote.isAvailable) {
      return quote;
    }

    final stronger = quotes[index + 1];

    if (stronger.isAvailable && quote.cost >= stronger.cost) {
      return (
        tier: quote.tier,
        targetPosition: quote.targetPosition,
        cost: quote.cost,
        headroom: quote.headroom,
        isAvailable: false,
      );
    }

    return quote;
  }).toList();
}

BoostQuote _quote({
  required List<LobbyRow> rows,
  required LobbyRow mine,
  required BoostTier tier,
}) {
  final targetPosition = _targetPositionOf(tier);
  final headroom = tier == .spotlight ? _spotlightHeadroom : 0.0;

  BoostQuote unavailable() => (
    tier: tier,
    targetPosition: targetPosition,
    cost: 0,
    headroom: headroom,
    isAvailable: false,
  );

  if (mine.position <= targetPosition) {
    return unavailable();
  }

  final held = rows.where((row) => row.position == targetPosition);

  if (held.isEmpty) {
    return unavailable();
  }

  // Strictly outbid the holder: equal commissions leave the tiebreak to the
  // backend, which does not promise us the better half of it.
  final gap = held.first.commission - mine.commission + _step;

  return (
    tier: tier,
    targetPosition: targetPosition,
    cost: max(_step, gap.ceilToDouble()) + headroom,
    headroom: headroom,
    isAvailable: true,
  );
}
