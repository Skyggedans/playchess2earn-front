import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/integration/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/watch/application/tournaments_adapter.dart';
import 'package:playchess2earn/src/features/watch/presentation/blocks/quiet_panel.dart';

final _serverNow = DateTime.utc(2026, 8, 23, 3);

TournamentCard _card({
  required String id,
  required String name,
  required DateTime startsAt,
  bool isReminded = false,
  double entryFee = 5,
  double prizePool = 1200,
  int playerCount = 64,
  int? ratingMin,
  int? ratingMax,
}) => TournamentCard(
  id: id,
  name: name,
  slug: id,
  visibility: .public,
  status: .scheduled,
  source: .platform,
  variant: .classic,
  speed: .blitz,
  timeBaseMs: 180000,
  timeIncrementMs: 2000,
  startsAt: startsAt,
  endsAt: startsAt.add(const Duration(hours: 1)),
  durationMins: 60,
  playerCount: playerCount,
  maxPlayers: 200,
  prizeModel: .free,
  entryFee: entryFee,
  prizePool: prizePool,
  prizes: const [],
  minReputation: 0,
  recordingMode: .off,
  isRated: true,
  isJoined: false,
  isReminded: isReminded,
  ratingMin: ratingMin,
  ratingMax: ratingMax,
  serverNow: _serverNow,
);

Future<void> _pump(
  WidgetTester tester, {
  List<TournamentCard>? schedule,
  Object? error,
  User? user,
  int liveCount = 2,
}) async {
  tester.view.physicalSize = const Size(1200, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      // The app retries failed builds; this is about what the panel shows once
      // the schedule HAS settled.
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(user)),
        nextTournamentsProvider.overrideWith(
          (ref) => error != null
              ? Future<List<TournamentCard>>.error(error)
              : Future.value(schedule ?? const <TournamentCard>[]),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: QuietPanel(liveCount: liveCount),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the panel says why it is quiet and what is on next', (
    tester,
  ) async {
    await _pump(
      tester,
      schedule: [
        _card(
          id: 't1',
          name: 'Dawn Blitz Arena',
          startsAt: DateTime.utc(2026, 8, 23, 6),
        ),
        _card(
          id: 't2',
          name: 'Crazyhouse Open',
          startsAt: DateTime.utc(2026, 8, 23, 9),
          entryFee: 10,
          prizePool: 2500,
          playerCount: 118,
        ),
      ],
    );

    expect(find.text('Quiet hours — only 2 money boards live'), findsOneWidget);
    expect(find.text('06:00'), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('UTC'), findsNWidgets(2));
    expect(find.text('Dawn Blitz Arena'), findsOneWidget);
    expect(find.text('1200'), findsOneWidget);
    expect(find.text('118'), findsOneWidget);
    expect(find.text('Remind me'), findsNWidgets(2));
  });

  testWidgets('a reminder already set reads as set', (tester) async {
    await _pump(
      tester,
      user: const User(id: 3, nickname: 'zugzwang_zoe'),
      schedule: [
        _card(
          id: 't1',
          name: 'Dawn Blitz Arena',
          startsAt: DateTime.utc(2026, 8, 23, 6),
          isReminded: true,
        ),
      ],
    );

    expect(find.text('Set'), findsOneWidget);
    expect(find.text('Remind me'), findsNothing);
  });

  testWidgets('a guest is invited to sign in rather than silently ignored', (
    tester,
  ) async {
    await _pump(
      tester,
      schedule: [
        _card(
          id: 't1',
          name: 'Dawn Blitz Arena',
          startsAt: DateTime.utc(2026, 8, 23, 6),
        ),
      ],
    );

    await tester.tap(find.text('Remind me'));
    await tester.pump();

    expect(
      find.text("Sign in and we'll ping you before it starts."),
      findsOneWidget,
    );
  });

  testWidgets('an empty window says so rather than showing nothing', (
    tester,
  ) async {
    await _pump(tester);

    expect(
      find.text('Nothing else is scheduled in the next 24 hours.'),
      findsOneWidget,
    );
  });

  testWidgets('a schedule that cannot load says so instead of throwing', (
    tester,
  ) async {
    await _pump(tester, error: Exception('offline'));

    expect(find.text('The schedule is catching up.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a single live board is one board, not one boards', (
    tester,
  ) async {
    await _pump(tester, liveCount: 1);

    expect(find.text('Quiet hours — only 1 money board live'), findsOneWidget);
  });

  testWidgets('each scheduled row names its speed, clock and who may enter', (
    tester,
  ) async {
    await _pump(
      tester,
      schedule: [
        _card(
          id: 't1',
          name: 'Dawn Blitz Arena',
          startsAt: DateTime.utc(2026, 8, 23, 6),
        ),
        _card(
          id: 't2',
          name: 'Club Night',
          startsAt: DateTime.utc(2026, 8, 23, 9),
          ratingMin: 1200,
          ratingMax: 1600,
        ),
      ],
    );

    // `design/watch-data.jsx:81`: "Blitz 3+2 · open", then the buy-in.
    expect(find.textContaining('Blitz 3+2 · open · buy-in'), findsOneWidget);
    expect(
      find.textContaining('Blitz 3+2 · 1200–1600 · buy-in'),
      findsOneWidget,
    );
  });
}
