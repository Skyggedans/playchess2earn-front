import 'dart:math';

import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';

/// How high a boost aims. The lobby is ranked by commission descending, so
/// "higher" always means "outbid whoever holds that place".
enum BoostTier { surface, front, spotlight }

/// Why a tier cannot be offered.
///
/// The three used to collapse into one `isAvailable: false`, so the panel told
/// every one of them the same thing — "your game is already at the top" — even
/// while the line above it read "yours sits at #20 of 32". They are different
/// facts and the player can act on two of them.
enum BoostUnavailable {
  /// The game already holds this place or better. Nothing to buy.
  alreadyAtOrAbove,

  /// A weaker tier that costs as much as the stronger one above it: in a lobby
  /// where nobody has bid yet, one coin reaches #3 and #1 alike.
  dominatedByStrongerTier,

  /// Nothing in the rows we were given holds that place, so there is no bid to
  /// outbid and no honest price to name.
  noRowHoldsThatPlace,
}

/// A priced boost option. [cost] is the amount to ADD to the game's standing
/// commission — the same number the backend reserves and adds.
///
/// [headroom] is the slack above the target's bid that [cost] buys; it is zero
/// for the tiers that only just clear the target. [unavailable] is null for a
/// tier that can be bought; otherwise it says which of the three reasons
/// applies, and only [BoostUnavailable.dominatedByStrongerTier] leaves [cost]
/// meaningful.
typedef BoostQuote = ({
  BoostTier tier,
  int targetPosition,
  double cost,
  double headroom,
  BoostUnavailable? unavailable,
});

extension BoostQuoteX on BoostQuote {
  bool get isAvailable => unavailable == null;
}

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
/// [rows] must hold the real top of the waiting list in backend order — the
/// ranking a boost moves within is the whole lobby, so pricing against a page
/// or a filtered view would quote the wrong bid.
List<BoostQuote> boostQuotes({
  required List<LobbyRow> rows,
  required LobbyRow mine,
}) {
  final quotes = BoostTier.values
      .map((tier) => _quote(rows: rows, mine: mine, tier: tier))
      .toList();

  return quotes.indexed.map<BoostQuote>((entry) {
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
        unavailable: .dominatedByStrongerTier,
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

  BoostQuote unavailable(BoostUnavailable reason) => (
    tier: tier,
    targetPosition: targetPosition,
    cost: 0,
    headroom: headroom,
    unavailable: reason,
  );

  if (mine.position <= targetPosition) {
    return unavailable(.alreadyAtOrAbove);
  }

  final held = rows.where((row) => row.position == targetPosition);

  if (held.isEmpty) {
    return unavailable(.noRowHoldsThatPlace);
  }

  // Strictly outbid the holder: equal commissions leave the tiebreak to the
  // backend, which does not promise us the better half of it.
  final gap = held.first.commission - mine.commission + _step;

  return (
    tier: tier,
    targetPosition: targetPosition,
    cost: max(_step, gap.ceilToDouble()) + headroom,
    headroom: headroom,
    unavailable: null,
  );
}
