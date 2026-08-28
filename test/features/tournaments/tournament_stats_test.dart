import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/my_record_block.dart';

/// The lobby's record card.
void main() {
  testWidgets('a player who has never entered one sees nothing', (
    tester,
  ) async {
    // A grid of zeroes says "you are bad at this"; saying nothing says
    // "this is not for you yet", which is the truth.
    await _pump(tester, _record(tournaments: 0));

    expect(find.text('My tournament record'), findsNothing);
  });

  testWidgets('the totals are the sum of the per-speed rows', (tester) async {
    // Every figure is chosen so the total cannot collide with any per-speed
    // cell: the card now shows both columns, so a total that happens to equal
    // one of its parts would prove nothing.
    await _pump(
      tester,
      _record(
        bySpeed: [
          _speed(.blitz, tournaments: 8, points: 96, wins: 3),
          _speed(.rapid, tournaments: 3, points: 24, wins: 2),
        ],
      ),
    );

    expect(find.text('11'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('a single speed does not get a breakdown of itself', (
    tester,
  ) async {
    await _pump(
      tester,
      _record(
        bySpeed: [_speed(.blitz, tournaments: 8, points: 96)],
      ),
    );

    expect(find.text('8 played'), findsNothing);
  });

  testWidgets('money is only shown once there is any', (tester) async {
    await _pump(
      tester,
      _record(
        bySpeed: [_speed(.blitz, tournaments: 8, points: 96)],
      ),
    );

    expect(find.text('Earned'.toUpperCase()), findsNothing);
  });

  testWidgets('winnings show when there are some', (tester) async {
    await _pump(
      tester,
      _record(
        bySpeed: [
          _speed(.blitz, tournaments: 8, points: 96, earned: 250),
        ],
      ),
    );

    expect(find.text('Earned'.toUpperCase()), findsOneWidget);
    expect(find.text('250'), findsOneWidget);
  });
}

Future<void> _pump(WidgetTester tester, TournamentRecord record) async {
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [tournamentRecordProvider.overrideWith((ref) async => record)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: MyRecordBlock()),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

TournamentSpeedRecord _speed(
  GameSpeedClass speed, {
  int tournaments = 0,
  int points = 0,
  int wins = 0,
  double earned = 0,
}) => TournamentSpeedRecord(
  speed: speed,
  tournaments: tournaments,
  points: points,
  wins: wins,
  earned: earned,
);

TournamentRecord _record({
  int? tournaments,
  List<TournamentSpeedRecord> bySpeed = const [],
}) => TournamentRecord(
  nickname: 'winged004',
  tournaments:
      tournaments ?? bySpeed.fold(0, (sum, it) => sum + it.tournaments),
  points: bySpeed.fold(0, (sum, it) => sum + it.points),
  wins: bySpeed.fold(0, (sum, it) => sum + it.wins),
  earned: bySpeed.fold(0, (sum, it) => sum + it.earned),
  bySpeed: bySpeed,
);
