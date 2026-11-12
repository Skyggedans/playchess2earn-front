import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/prize_race.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/prize_race_block.dart';

import 'tournament_fixtures.dart';

/// Five players, sorted as the server sorts them.
final _field = [
  standingFixture(rank: 1, userId: 1, nickname: 'anna', points: 14),
  standingFixture(rank: 2, userId: 2, nickname: 'boris', points: 11),
  standingFixture(rank: 3, userId: 3, nickname: 'chen', points: 9),
  standingFixture(rank: 4, userId: 4, nickname: 'dana', points: 9),
  standingFixture(rank: 5, userId: 5, nickname: 'emil', points: 6),
];

/// Who is winning, and who is one result away from it. The table has always
/// held this; nothing on the page said it.
void main() {
  group('prizeRaceOf', () {
    test('a free arena races for the podium', () {
      final race = prizeRaceOf(_field, paidPlaces: 0)!;

      expect(race.places, 3);
      expect(race.leaders.map((it) => it.nickname), ['anna', 'boris', 'chen']);
      expect(race.chasers.map((it) => it.standing.nickname), ['dana', 'emil']);
      // Level on points with the last place is still behind it.
      expect(race.chasers.map((it) => it.pointsBehind), [0, 3]);
    });

    test('a paid arena races for its last paid place, however deep', () {
      final race = prizeRaceOf(_field, paidPlaces: 4)!;

      expect(race.places, 4);
      // The strip shows a podium; the line is drawn where the money stops.
      expect(race.leaders.map((it) => it.nickname), ['anna', 'boris', 'chen']);
      expect(race.lastPaid?.nickname, 'dana');
      expect(race.chasers.single.standing.nickname, 'emil');
      expect(race.chasers.single.pointsBehind, 3);
    });

    test('a field smaller than the places has nobody chasing', () {
      final race = prizeRaceOf(_field.take(2).toList(), paidPlaces: 0)!;

      expect(race.leaders, hasLength(2));
      expect(race.chasers, isEmpty);
      expect(race.lastPaid, isNull);
    });

    test('there is no race before anybody has a point', () {
      final idle = _field.map((it) => it.copyWith(points: 0)).toList();

      expect(prizeRaceOf(idle, paidPlaces: 0), isNull);
      expect(prizeRaceOf(const [], paidPlaces: 3), isNull);
    });
  });

  group('PrizeRaceBlock', () {
    testWidgets('names the leaders, their points and who is chasing', (
      tester,
    ) async {
      await _pump(tester, tournamentFixture(), _field);

      expect(find.text('RACE FOR THE PODIUM'), findsOneWidget);
      expect(find.text('anna'), findsOneWidget);
      expect(find.text('14 pts'), findsOneWidget);
      expect(find.text('chen'), findsOneWidget);
      expect(find.text('dana'), findsOneWidget);
      expect(find.text('level on points'), findsOneWidget);
      expect(find.text('3 pts behind'), findsOneWidget);
    });

    testWidgets('says what each place pays when the arena has a prize', (
      tester,
    ) async {
      final paid = tournamentFixture().copyWith(
        prize: tournamentFixture().prize.copyWith(
          model: .funded,
          pool: 100,
          places: const [
            TournamentPrizePlace(
              place: 1,
              amount: 50,
              sponsorBoost: 0,
              isPaid: false,
            ),
            TournamentPrizePlace(
              place: 2,
              amount: 30,
              sponsorBoost: 0,
              isPaid: false,
            ),
            TournamentPrizePlace(
              place: 3,
              amount: 20,
              sponsorBoost: 0,
              isPaid: false,
            ),
          ],
        ),
      );

      await _pump(tester, paid, _field, paidPlaces: 3);

      expect(find.text('PRIZE RACE'), findsOneWidget);
      expect(find.text('top 3 paid'), findsOneWidget);
      expect(find.text('50'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
    });

    testWidgets('follows the live frame when a place changes hands', (
      tester,
    ) async {
      await _pump(
        tester,
        tournamentFixture(),
        _field,
        frame: liveFrameFixture(
          standings: [
            liveRowFixture(rank: 1, userId: 2, nickname: 'boris', points: 15),
            liveRowFixture(rank: 2, userId: 1, nickname: 'anna', points: 14),
            liveRowFixture(rank: 3, userId: 3, nickname: 'chen', points: 9),
          ],
        ),
      );

      await tester.pump(const Duration(seconds: 1));

      expect(find.text('15 pts'), findsOneWidget);
    });

    testWidgets('draws nothing before the first point', (tester) async {
      await _pump(
        tester,
        tournamentFixture(),
        _field.map((it) => it.copyWith(points: 0)).toList(),
      );

      expect(find.text('RACE FOR THE PODIUM'), findsNothing);
    });
  });
}

Future<void> _pump(
  WidgetTester tester,
  Tournament tournament,
  List<TournamentStanding> standings, {
  int paidPlaces = 0,
  TournamentLiveStandings? frame,
}) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        tournamentStandingsProvider(tournament.id, 0).overrideWith(
          (ref) async => TournamentStandingsPage(
            items: standings,
            total: standings.length,
            page: 0,
            size: 50,
            paidPlaces: paidPlaces,
            serverNow: tournament.serverNow,
          ),
        ),
        tournamentLiveControllerProvider(
          tournament.id,
        ).overrideWith(() => _Live(frame)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PrizeRaceBlock(tournament: tournament),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

class _Live extends TournamentLiveController {
  _Live(this._frame);

  final TournamentLiveStandings? _frame;

  @override
  Stream<TournamentLiveStandings> build(String tournamentId) {
    final frame = _frame;

    return frame == null ? const Stream.empty() : Stream.value(frame);
  }
}
