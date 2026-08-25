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

Future<void> _pumpAt(WidgetTester tester, double area) async {
  tester.view.physicalSize = const Size(1440, 1600);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        watchHighlightsProvider.overrideWith(
          (ref) => Future.value(_highlights),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Align(
                alignment: .topLeft,
                child: SizedBox(width: area, child: const WatchRail()),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('in the narrow side rail the cards stay stacked', (tester) async {
    await _pumpAt(tester, 320);

    final pools = tester.getTopLeft(find.byType(TopPoolsCard));
    final earners = tester.getTopLeft(find.byType(TopEarnersCard));

    expect(earners.dx, pools.dx);
    expect(earners.dy, greaterThan(pools.dy));
  });

  testWidgets('stacked under the boards the cards go side by side', (
    tester,
  ) async {
    await _pumpAt(tester, 900);

    final pools = tester.getTopLeft(find.byType(TopPoolsCard));
    final earners = tester.getTopLeft(find.byType(TopEarnersCard));

    expect(earners.dy, pools.dy);
    expect(earners.dx, greaterThan(pools.dx));
  });
}
