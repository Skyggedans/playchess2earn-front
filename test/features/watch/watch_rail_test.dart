import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/watch/application/providers.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_highlights.dart';
import 'package:playchess2earn/src/features/watch/presentation/blocks/watch_rail.dart';

const _highlights = WatchHighlights(
  topPools: [
    WatchPoolRow(
      rank: 1,
      gameId: 'g1',
      variant: .classic,
      pool: 2140,
      isLive: true,
      whiteNickname: 'kingslayer_x',
      blackNickname: 'angryswan732',
    ),
    WatchPoolRow(
      rank: 2,
      gameId: 'g2',
      variant: .chess960,
      pool: 1480,
      isLive: false,
      whiteNickname: 'silentrook88',
      blackNickname: 'kingslayer_x',
    ),
  ],
  topEarners: [
    WatchEarnerRow(
      rank: 1,
      userId: 7,
      nickname: 'zugzwang_zoe',
      games: 14,
      wins: 11,
      profit: 412,
    ),
  ],
);

Future<void> _pump(
  WidgetTester tester, {
  WatchHighlights? highlights,
  Object? error,
}) async {
  tester.view.physicalSize = const Size(420, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      // The app retries failed builds, so an errored provider spends a while
      // back in loading. This is about what the rail shows once it HAS settled.
      retry: (_, _) => null,
      overrides: [
        watchHighlightsProvider.overrideWith(
          (ref) => error != null
              ? Future<WatchHighlights>.error(error)
              : Future.value(highlights ?? const WatchHighlights()),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(width: 320, child: WatchRail()),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('both boards render, with the day\'s numbers', (tester) async {
    await _pump(tester, highlights: _highlights);

    expect(find.text('Biggest pots today'), findsOneWidget);
    expect(find.text('Biggest winnings today'), findsOneWidget);
    expect(find.text('kingslayer_x vs angryswan732'), findsOneWidget);
    expect(find.text('2140'), findsOneWidget);
    expect(find.text('zugzwang_zoe'), findsOneWidget);
    expect(find.text('+412'), findsOneWidget);
    expect(find.text('14 games · 79% win'), findsOneWidget);
  });

  testWidgets('only a board still being played is badged live', (tester) async {
    await _pump(tester, highlights: _highlights);

    expect(find.text('LIVE'), findsOneWidget);
    expect(find.textContaining('· live now'), findsOneWidget);
    expect(find.textContaining('· finished'), findsOneWidget);
  });

  testWidgets('a rail that cannot load says so instead of throwing', (
    tester,
  ) async {
    await _pump(tester, error: Exception('offline'));

    expect(find.text('Standings are catching up.'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a quiet day says nothing has settled rather than showing zeroes',
    (tester) async {
      await _pump(tester);

      expect(find.text('No money boards yet today.'), findsOneWidget);
      expect(find.text('Nobody is ahead on the day yet.'), findsOneWidget);
    },
  );
}
