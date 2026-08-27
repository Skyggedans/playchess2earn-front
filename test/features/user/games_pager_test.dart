import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/games_tab.dart';

import 'profile_fixtures.dart';

const int _userId = 7;

/// The pager drew every page number in one Row.
///
/// Fine for the three pages a normal account has; at 65 pages it ran 1072
/// pixels off the right edge of a 1500-wide window, which is a rendering error
/// and not merely ugly. Nothing caught it because no test had ever paged a
/// history longer than a handful of games.
List<ProfileGame> _games(int count) => List.generate(
  count,
  (i) => ProfileGame(
    id: 'g-$i',
    variant: GameVariant.classic,
    speed: GameSpeedClass.blitz,
    timeBase: 300000,
    timeIncrement: 0,
    opponentNickname: 'opp$i',
    opponentRating: 1300,
    side: GameSide.white,
    winnerSide: GameSide.white,
    ratingDelta: 8,
    stake: 10,
    money: 10,
    playedAt: DateTime(2026, 8, 20).subtract(Duration(days: i)),
  ),
);

Future<void> _pump(WidgetTester tester, int count) async {
  await tester.binding.setSurfaceSize(const Size(1500, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        profileGamesProvider(
          _userId,
        ).overrideWith((ref) => Future.value(_games(count))),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: GamesTab(user: profileUserFixture(), userId: _userId),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Finder _pageNumber(String label) => find.descendant(
  of: find.byKey(const Key('games-pager')),
  matching: find.text(label),
);

Finder get _gap => find.descendant(
  of: find.byKey(const Key('games-pager')),
  matching: find.text('…'),
);

void main() {
  testWidgets('a short history still numbers every page', (tester) async {
    // 24 games is three pages, and all three are worth drawing.
    await _pump(tester, 24);

    for (final page in ['1', '2', '3']) {
      expect(_pageNumber(page), findsOneWidget);
    }

    expect(_gap, findsNothing);
  });

  testWidgets('a long history elides the middle instead of overflowing', (
    tester,
  ) async {
    // The test fails on its own if the row overflows — that is a thrown
    // assertion, not a cosmetic complaint.
    await _pump(tester, 520);

    expect(_pageNumber('1'), findsOneWidget);
    expect(_pageNumber('65'), findsOneWidget);
    expect(_gap, findsWidgets);
  });

  testWidgets('both ends stay reachable from the middle', (tester) async {
    await _pump(tester, 520);

    await tester.tap(_pageNumber('65'));
    await tester.pumpAndSettle();

    // From the last page: the first is still one tap away, the current page has
    // its neighbour, and the run in between is elided on the left.
    expect(_pageNumber('1'), findsOneWidget);
    expect(_pageNumber('64'), findsOneWidget);
    expect(_gap, findsWidgets);
  });
}
