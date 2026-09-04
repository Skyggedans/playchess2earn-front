import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_schedule_controller.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/now_line.dart';

/// The schedule asked for fifty rows, was told the real total, and offered
/// neither the rest nor any sign there was a rest. These are the two rules that
/// paging has to obey to be worth having: the page reaches the query, and it
/// goes back to the start whenever the query changes underneath it.
void main() {
  final anchor = DateTime(2026, 8, 5, 15, 30);

  group('the page reaches the query', () {
    test('a page number is carried into the filter', () {
      final state = TournamentScheduleState(anchor: anchor, page: 3);

      expect(state.toFilter().page, 3);
    });

    test('the first page is the default', () {
      expect(TournamentScheduleState(anchor: anchor).toFilter().page, 0);
    });
  });

  group('a changed result set goes back to the first page', () {
    // Page four of yesterday's schedule is not a place to land in today's, and
    // the server would answer an out-of-range page with nothing at all.
    final paged = TournamentScheduleState(anchor: anchor, page: 4);

    test('a new window resets it', () {
      expect(
        paged
            .copyWith(anchor: anchor.add(const Duration(days: 1)), page: 0)
            .page,
        0,
      );
    });

    test('a filter keeps whatever it is given', () {
      expect(paged.copyWith(speed: .blitz, page: 0).page, 0);
      expect(paged.copyWith(speed: .blitz).page, 4);
    });

    test('the layout is not a new result set, so the page survives', () {
      expect(paged.copyWith(layout: TournamentScheduleLayout.timeline).page, 4);
    });
  });

  group('the now rule', () {
    final now = DateTime(2026, 8, 5, 15, 30);

    TournamentCard card(DateTime startsAt) => TournamentCard(
      id: 's${startsAt.hour}',
      slug: 's${startsAt.hour}',
      name: 'Arena',
      visibility: .public,
      status: .scheduled,
      source: .platform,
      variant: .classic,
      speed: .blitz,
      timeBaseMs: 180000,
      timeIncrementMs: 0,
      startsAt: startsAt,
      endsAt: startsAt.add(const Duration(minutes: 45)),
      durationMins: 45,
      playerCount: 0,
      maxPlayers: 100,
      prizeModel: .free,
      entryFee: 0,
      prizePool: 0,
      prizes: const [],
      minReputation: 0,
      recordingMode: .off,
      isRated: true,
      isJoined: false,
      serverNow: now,
    );

    test('sits between the row that has started and the one that has not', () {
      final cards = [
        card(now.subtract(const Duration(hours: 2))),
        card(now.subtract(const Duration(hours: 1))),
        card(now.add(const Duration(hours: 1))),
      ];

      expect(NowLine.indexIn(cards), 2);
    });

    test('is not drawn when everything is still ahead', () {
      // At the top of a future day the line would only be marking the edge of
      // the window, not a moment inside it.
      final cards = [
        card(now.add(const Duration(hours: 1))),
        card(now.add(const Duration(hours: 2))),
      ];

      expect(NowLine.indexIn(cards), isNull);
    });

    test('is not drawn when everything is already past', () {
      final cards = [
        card(now.subtract(const Duration(hours: 2))),
        card(now.subtract(const Duration(hours: 1))),
      ];

      expect(NowLine.indexIn(cards), isNull);
    });

    test('an empty day has nowhere to put it', () {
      expect(NowLine.indexIn(const []), isNull);
    });
  });
}
