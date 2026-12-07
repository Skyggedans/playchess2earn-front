import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/boost_quote.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

LobbyRow _row({
  required int position,
  required double commission,
  bool mine = false,
}) => (
  id: 'g$position',
  name: 'p$position',
  title: null,
  backerBadgeLabel: null,
  backerBadgeIcon: null,
  rating: 1500,
  reputation: 80,
  mode: GameVariant.classic,
  tc: '5+0',
  stake: '10',
  rec: false,
  wait: 0,
  isOnline: true,
  lastSeen: null,
  mine: mine,
  commission: commission,
  position: position,
);

BoostQuote _tier(List<BoostQuote> quotes, BoostTier tier) =>
    quotes.firstWhere((quote) => quote.tier == tier);

void main() {
  group('boostQuotes', () {
    test('prices a tier from the commission of the row it must outbid', () {
      final rows = [
        _row(position: 1, commission: 30),
        _row(position: 2, commission: 20),
        _row(position: 3, commission: 12),
        _row(position: 8, commission: 2, mine: true),
      ];

      final quotes = boostQuotes(rows: rows, mine: rows.last);

      // 12 held at #3, 2 already bid, +1 to strictly outbid it.
      expect(_tier(quotes, .surface).cost, 11);
      // 30 held at #1, 2 already bid, +1.
      expect(_tier(quotes, .front).cost, 29);
      // Same as front, plus the headroom the spotlight tier buys.
      expect(_tier(quotes, .spotlight).cost, 39);
      expect(_tier(quotes, .spotlight).headroom, 10);
    });

    test('rounds a fractional gap up to the next whole unit', () {
      final rows = [
        _row(position: 1, commission: 5.4),
        _row(position: 2, commission: 0, mine: true),
      ];

      final quotes = boostQuotes(rows: rows, mine: rows.last);

      expect(_tier(quotes, .front).cost, 7);
    });

    test('offers no tier the game already sits at or above', () {
      final rows = [
        _row(position: 1, commission: 9, mine: true),
        _row(position: 2, commission: 4),
        _row(position: 3, commission: 1),
      ];

      final quotes = boostQuotes(rows: rows, mine: rows.first);

      expect(quotes.every((quote) => !quote.isAvailable), isTrue);
      expect(
        quotes.every((quote) => quote.unavailable == .alreadyAtOrAbove),
        isTrue,
      );
    });

    test('drops a weaker tier that costs as much as the stronger one', () {
      // Nobody has bid: one unit reaches #3 and #1 alike, so offering both
      // would quote the same price for strictly less.
      final rows = [
        _row(position: 1, commission: 0),
        _row(position: 2, commission: 0),
        _row(position: 3, commission: 0),
        _row(position: 4, commission: 0, mine: true),
      ];

      final quotes = boostQuotes(rows: rows, mine: rows.last);

      expect(
        _tier(quotes, .surface).unavailable,
        BoostUnavailable.dominatedByStrongerTier,
      );
      expect(_tier(quotes, .front).isAvailable, isTrue);
      expect(_tier(quotes, .front).cost, 1);
    });

    test('says so when nothing it was given holds the place it aims at', () {
      // Rows holding only positions 20+ have nothing at #1 or #3 to outbid.
      // This used to be indistinguishable from "already at the top", which is
      // what the panel then told a game sitting at #21.
      final rows = [
        _row(position: 20, commission: 3),
        _row(position: 21, commission: 1, mine: true),
      ];

      final quotes = boostQuotes(rows: rows, mine: rows.last);

      expect(quotes.every((quote) => !quote.isAvailable), isTrue);
      expect(
        quotes.every((quote) => quote.unavailable == .noRowHoldsThatPlace),
        isTrue,
      );
    });

    test('never quotes below the minimum step, even against a richer bid', () {
      final rows = [
        _row(position: 1, commission: 1),
        _row(position: 2, commission: 50, mine: true),
      ];

      final quotes = boostQuotes(rows: rows, mine: rows.last);

      // Position, not commission, decides who is above whom — the backend can
      // hand us a page whose order disagrees with the bids we can see.
      expect(_tier(quotes, .front).cost, 1);
    });
  });
}
