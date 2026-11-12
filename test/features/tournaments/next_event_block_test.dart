import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/next_event_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

import 'tournament_fixtures.dart';

final _serverNow = DateTime.utc(2026, 11, 12, 0, 28, 44);

final _next = TournamentCard(
  id: 'arena-2',
  name: 'Hourly Bullet Arena',
  slug: 'arena-2',
  visibility: .public,
  status: .scheduled,
  source: .platform,
  variant: .classic,
  speed: .bullet,
  timeBaseMs: 60000,
  timeIncrementMs: 0,
  startsAt: _serverNow.add(const Duration(minutes: 31, seconds: 16)),
  endsAt: _serverNow.add(const Duration(minutes: 76, seconds: 16)),
  durationMins: 45,
  playerCount: 3,
  maxPlayers: 500,
  prizeModel: .free,
  entryFee: 0,
  prizePool: 0,
  prizes: const [],
  minReputation: 0,
  recordingMode: .off,
  isRated: true,
  isJoined: false,
  serverNow: _serverNow,
);

/// The page of a tournament that is over, or was cancelled, was a dead end: a
/// status, a disabled button and nowhere to go. It now names the next event.
void main() {
  const id = 'tourney000001';

  testWidgets('names the next event and counts down to it', (tester) async {
    await _pump(tester, id: id, next: _next);

    expect(find.text('UP NEXT'), findsOneWidget);
    expect(find.text('Hourly Bullet Arena'), findsOneWidget);
    expect(find.text('31:16'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));

    expect(find.text('31:15'), findsOneWidget);
    expect(find.text('Open tournament'), findsOneWidget);
  });

  testWidgets('says so when the next event is already being played', (
    tester,
  ) async {
    await _pump(
      tester,
      id: id,
      next: _next.copyWith(
        status: .running,
        startsAt: _serverNow.subtract(const Duration(minutes: 5)),
        endsAt: _serverNow.add(const Duration(minutes: 40)),
      ),
    );

    expect(find.text('PLAYING NOW'), findsOneWidget);
    expect(find.text('40:00'), findsOneWidget);
  });

  testWidgets('draws nothing when there is no next event', (tester) async {
    await _pump(tester, id: id, next: null);

    expect(find.text('UP NEXT'), findsNothing);
    expect(find.text('Open tournament'), findsNothing);
  });

  group('upNextOf', () {
    test('passes over the tournament on screen and anything over', () {
      final own = _next.copyWith(id: id, status: .canceled);
      final done = _next.copyWith(id: 'arena-0', status: .completed);

      expect(upNextOf([own, done, _next], excludingId: id), _next);
      expect(upNextOf([own, done], excludingId: id), isNull);
    });
  });

  group('the prize note', () {
    testWidgets('does not call a cancelled free event paid out', (
      tester,
    ) async {
      late String free;
      late String paid;

      final settled = tournamentFixture().prize.copyWith(isPaidOut: true);

      await tester.pumpWidget(
        TranslationProvider(
          child: Builder(
            builder: (context) {
              free = formatPrizeNote(context, settled);
              paid = formatPrizeNote(
                context,
                settled.copyWith(model: .paidEntry),
              );

              return const SizedBox.shrink();
            },
          ),
        ),
      );

      // Nothing was ever going to be paid.
      expect(free, 'Free & rated — points and rating only');
      expect(paid, 'Paid out');
    });
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required String id,
  required TournamentCard? next,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        upNextTournamentProvider(id).overrideWith((ref) async => next),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: NextEventBlock(tournamentId: id)),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}
