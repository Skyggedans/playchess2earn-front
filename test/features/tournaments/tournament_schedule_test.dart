import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_schedule_controller.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// The lobby resolves Day / Week / Month into absolute bounds itself, because
/// only the client knows its timezone. These are the boundaries the server is
/// then handed verbatim.
void main() {
  // A Wednesday, mid-afternoon.
  final anchor = DateTime(2026, 8, 5, 15, 30);

  group('window bounds', () {
    test('a day runs from local midnight to the next', () {
      const view = TournamentScheduleView.day;
      final state = TournamentScheduleState(anchor: anchor, view: view);

      expect(state.from, DateTime(2026, 8, 5));
      expect(state.to, DateTime(2026, 8, 6));
    });

    test('a week starts on Monday, whichever day the anchor falls on', () {
      final state = TournamentScheduleState(
        anchor: anchor,
        view: TournamentScheduleView.week,
      );

      expect(state.from, DateTime(2026, 8, 3));
      expect(state.to, DateTime(2026, 8, 10));
      expect(state.from.weekday, DateTime.monday);
    });

    test('a month runs to the first of the next one', () {
      final state = TournamentScheduleState(
        anchor: anchor,
        view: TournamentScheduleView.month,
      );

      expect(state.from, DateTime(2026, 8));
      expect(state.to, DateTime(2026, 9));
    });

    test('stepping a month lands on the next month, not 30 days later', () {
      final state = TournamentScheduleState(
        anchor: DateTime(2026, 1, 31),
        view: TournamentScheduleView.month,
      );

      expect(state.shifted(1), DateTime(2026, 2));
    });

    test('stepping a week moves exactly seven days', () {
      final state = TournamentScheduleState(
        anchor: anchor,
        view: TournamentScheduleView.week,
      );

      expect(state.shifted(1), anchor.add(const Duration(days: 7)));
      expect(state.shifted(-1), anchor.subtract(const Duration(days: 7)));
    });
  });

  group('filter mapping', () {
    test('an untouched filter row asks for no filtering at all', () {
      final filter = TournamentScheduleState(anchor: anchor).toFilter();

      expect(filter.variant, isNull);
      expect(filter.speed, isNull);
      expect(filter.source, isNull);
      expect(filter.prizeModel, isNull);
      expect(filter.minDurationMins, isNull);
      expect(filter.maxDurationMins, isNull);
      expect(filter.isJoinedOnly, isFalse);
    });

    test('a duration band becomes the range the server queries on', () {
      final filter = TournamentScheduleState(
        anchor: anchor,
        duration: TournamentDurationBand.medium,
      ).toFilter();

      expect(filter.minDurationMins, 30);
      expect(filter.maxDurationMins, 60);
    });

    test('the open-ended bands leave the missing side unbounded', () {
      final short = TournamentScheduleState(
        anchor: anchor,
        duration: TournamentDurationBand.short,
      ).toFilter();

      final marathon = TournamentScheduleState(
        anchor: anchor,
        duration: TournamentDurationBand.marathon,
      ).toFilter();

      expect(short.minDurationMins, isNull);
      expect(short.maxDurationMins, 30);
      expect(marathon.minDurationMins, 180);
      expect(marathon.maxDurationMins, isNull);
    });

    test('every chosen filter reaches the query', () {
      final filter = TournamentScheduleState(
        anchor: anchor,
        variant: GameVariant.crazyHouse,
        speed: GameSpeedClass.rapid,
        source: TournamentSource.platform,
        prizeModel: TournamentPrizeModel.paidEntry,
        query: 'blitz',
        isJoinedOnly: true,
      ).toFilter();

      expect(filter.variant, GameVariant.crazyHouse);
      expect(filter.speed, GameSpeedClass.rapid);
      expect(filter.source, TournamentSource.platform);
      expect(filter.prizeModel, TournamentPrizeModel.paidEntry);
      expect(filter.query, 'blitz');
      expect(filter.isJoinedOnly, isTrue);
    });

    test('two identical filters are the same value', () {
      // The filter is a Riverpod family key: without value equality the lobby
      // would mint a new provider on every rebuild and refetch forever.
      final a = TournamentScheduleState(anchor: anchor).toFilter();
      final b = TournamentScheduleState(anchor: anchor).toFilter();

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });
  });
}
