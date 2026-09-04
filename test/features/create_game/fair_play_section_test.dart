import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

void main() {
  Game game({required String bet, bool recordable = false}) =>
      Game.defaults().copyWith(
        bet: Money.fromNum(num.parse(bet), isoCode: 'USDT'),
        recordable: recordable,
      );

  Future<void> pump(
    WidgetTester tester,
    Game draft, {
    void Function(Game)? onUpdated,
  }) {
    return tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 420,
              child: FairPlaySection(
                game: draft,
                onGameUpdated: onUpdated ?? (_) {},
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('a casual game may still refuse to be recorded', (tester) async {
    await pump(tester, game(bet: '0'));

    expect(find.text('Off'), findsOneWidget);
    expect(find.text('Full'), findsOneWidget);
  });

  testWidgets('a staked game is not offered the choice', (tester) async {
    // The server rejects a staked game that is not recorded, so an option that
    // cannot be taken would only produce an error at the end of the form.
    await pump(tester, game(bet: '10'));

    expect(find.text('Off'), findsNothing);
    expect(find.text('Required'), findsOneWidget);
  });

  testWidgets('a staked game reads as recorded even from an unrecorded draft', (
    tester,
  ) async {
    // The stake can be raised after the toggle was turned off; the panel must
    // then show what will actually happen, not the stale choice.
    await pump(tester, game(bet: '10'));

    // The capture glyphs, which is how the option says what it does now.
    expect(find.byIcon(Icons.videocam_outlined), findsOneWidget);
    expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
  });

  testWidgets('tapping the locked option changes nothing', (tester) async {
    Game? updated;

    await pump(tester, game(bet: '10'), onUpdated: (next) => updated = next);
    await tester.tap(find.text('Required'));
    await tester.pump();

    expect(updated, isNull);
  });

  testWidgets('choosing to record a casual game reports the change', (
    tester,
  ) async {
    Game? updated;

    await pump(tester, game(bet: '0'), onUpdated: (next) => updated = next);
    await tester.tap(find.text('Full'));
    await tester.pump();

    expect(updated?.recordable, isTrue);
  });
}
