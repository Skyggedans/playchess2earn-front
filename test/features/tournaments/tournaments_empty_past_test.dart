import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_schedule_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/pages/tournaments_page.dart';

Future<void> _pump(WidgetTester tester, {double width = 1400}) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        tournamentScheduleProvider.overrideWith(
          (ref, filter) async =>
              const TournamentPage(items: [], total: 0, page: 0, size: 50),
        ),
        nextTournamentProvider.overrideWith((ref, after) async => null),
        tournamentRecordProvider.overrideWith(
          (ref) async => const TournamentRecord(
            nickname: 'winged004',
            tournaments: 0,
            points: 0,
            wins: 0,
            earned: 0,
            bySpeed: [],
          ),
        ),
        tournamentLeaderboardProvider.overrideWith(
          (ref, speed) async => const <TournamentLeaderRow>[],
        ),
        liveGamesProvider.overrideWith(
          (ref) => Stream.value(const IListConst<GameState>([])),
        ),
        watchPulseProvider.overrideWith(
          (ref) => Stream.value(const WatchPulse()),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: TournamentsPage()),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

/// `design/errors-system.jsx:101`: an empty window offers a way back to what
/// already happened, not only forward to creating something.
void main() {
  testWidgets('an empty window offers the past tournaments, and the button '
      'moves the schedule back a window', (tester) async {
    await _pump(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(TournamentsPage)),
    );

    final before = container.read(tournamentScheduleControllerProvider).from;
    final past = find.text(t.tournaments.empty.seePast);

    expect(find.text(t.tournaments.empty.title), findsOneWidget);
    expect(past, findsOneWidget);

    await tester.tap(past);
    await tester.pump();

    final after = container.read(tournamentScheduleControllerProvider).from;

    expect(after.isBefore(before), isTrue);
  });

  testWidgets('on a phone the empty window\'s buttons fit', (tester) async {
    await _pump(tester, width: 390);

    expect(tester.takeException(), isNull);

    final past = tester.getRect(find.text(t.tournaments.empty.seePast));

    expect(past.right, lessThanOrEqualTo(390));
    expect(past.width, greaterThan(0));
  });
}
