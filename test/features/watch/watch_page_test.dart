import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/watch/presentation/pages/watch_page.dart';

Future<void> _pump(
  WidgetTester tester, {
  required Stream<IList<GameState>> live,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(null)),
        liveGamesProvider.overrideWith((ref) => live),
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
}
