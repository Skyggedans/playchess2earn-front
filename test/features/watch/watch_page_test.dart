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
import 'package:playchess2earn/src/features/watch/presentation/pages/watch_page.dart';

Future<void> _pump(
  WidgetTester tester, {
  required Stream<IList<GameState>> live,
  WatchPulse? pulse,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(null)),
        liveGamesProvider.overrideWith((ref) => live),
        watchPulseProvider.overrideWith(
          (ref) => pulse == null ? const Stream.empty() : Stream.value(pulse),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const WatchPage(),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('with no live games settled, the hub shows the quiet state', (
    tester,
  ) async {
    await _pump(tester, live: Stream.value(const IListConst<GameState>([])));

    expect(find.textContaining('Quiet hours'), findsOneWidget);
    // The masthead still renders, reporting zero live boards.
    expect(find.textContaining('0 live boards'), findsOneWidget);
  });

  testWidgets('the masthead reports the platform, not the snapshot', (
    tester,
  ) async {
    await _pump(
      tester,
      live: Stream.value(const IListConst<GameState>([])),
      pulse: const WatchPulse(boards: 1284, watching: 8400),
    );

    // The snapshot is capped at thirty boards and carries no watchers, so both
    // of these can only come from the pulse frame.
    expect(find.textContaining('1284 live boards'), findsOneWidget);
    expect(find.textContaining('8.4k watching'), findsOneWidget);
  });

  testWidgets('with no pulse yet, the hub counts what it can see and says '
      'nothing about watchers', (tester) async {
    await _pump(tester, live: Stream.value(const IListConst<GameState>([])));

    expect(find.textContaining('watching'), findsNothing);
  });
}
