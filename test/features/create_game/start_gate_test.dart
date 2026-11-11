import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/responsible/application/responsible_provider.dart';

/// The two things that must stop the primary action, and until now stopped
/// neither it nor the quick-pair beside it: a stake over the cap the player set,
/// and the ten-minute breather they asked for in the reality check.
Future<void> _pump(
  WidgetTester tester, {
  required num bet,
  double? stakeCapUsd,
  bool isOnBreather = false,
}) async {
  await tester.binding.setSurfaceSize(const Size(900, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final container = ProviderContainer();

  addTearDown(container.dispose);

  if (isOnBreather) {
    container.read(moneyPlayPauseProvider.notifier).startBreather();
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 460,
              child: StartGameSection(
                game: Game.defaults().copyWith(
                  bet: Money.fromNum(bet, isoCode: 'USDT'),
                ),
                balance: 500,
                onAddFunds: (_) {},
                stakeCapUsd: stakeCapUsd,
                onReviewLimits: () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// Whether pressing the button labelled [label] would do anything.
///
/// The kit's buttons keep their callback private, so the question is asked of
/// the `GestureDetector` they end up rendering — which is the thing a finger
/// actually meets.
bool _isLive(WidgetTester tester, String label) {
  final button = find.ancestor(
    of: find.text(label),
    matching: find.byType(GestureDetector),
  );

  if (button.evaluate().isEmpty) return false;

  return tester.widget<GestureDetector>(button.first).onTap != null;
}

void main() {
  testWidgets('under the cap both actions stay live', (tester) async {
    await _pump(tester, bet: 5, stakeCapUsd: 10);

    expect(_isLive(tester, 'Start the battle & win'), isTrue);
    expect(_isLive(tester, 'Find an opponent'), isTrue);
  });

  testWidgets('a stake over the cap darkens the start button and quick pair', (
    tester,
  ) async {
    // The cap reached the preset chips and stopped there. A typed amount, or a
    // preset chosen before the cap was lowered, walked past a live CTA into a
    // refusal the player only met after pressing it.
    await _pump(tester, bet: 25, stakeCapUsd: 10);

    expect(_isLive(tester, 'Start the battle & win'), isFalse);
    expect(_isLive(tester, 'Find an opponent'), isFalse);
    expect(find.textContaining('Above your \$10 stake limit'), findsOneWidget);
  });

  testWidgets(
    'the ten-minute breather stops money play and says for how long',
    (tester) async {
      await _pump(tester, bet: 5, isOnBreather: true);

      expect(_isLive(tester, 'Start the battle & win'), isFalse);
      expect(_isLive(tester, 'Find an opponent'), isFalse);
      expect(find.textContaining('money play resumes in'), findsOneWidget);
    },
  );

  testWidgets('the breather leaves a free game alone', (tester) async {
    // The break is about money play. Casual chess and puzzles stay open, which
    // is exactly what the copy promises.
    await _pump(tester, bet: 0, isOnBreather: true);

    expect(_isLive(tester, 'Start the battle & win'), isTrue);
    expect(_isLive(tester, 'Find an opponent'), isTrue);
  });

  // A table with nothing on it promised "& win" (EG-721).
  testWidgets('a free table is started as a free game, with no win promised', (
    tester,
  ) async {
    await _pump(tester, bet: 0);

    expect(_isLive(tester, 'Start a free game'), isTrue);
    expect(find.text('Start the battle & win'), findsNothing);
  });
}
