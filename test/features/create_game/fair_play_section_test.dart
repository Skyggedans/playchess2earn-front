import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// The creator decides whether a game is played on the record, at any stake:
/// both choices are offered, and what is drawn as chosen is what the
/// draft will send.
void main() {
  final cg = t.home.cg;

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
                isScreenCapable: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The border an option is drawn with: the house gold when it is the one
  /// chosen, the plain line otherwise.
  Color borderOf(WidgetTester tester, String name) {
    final option = tester.widget<Container>(
      find
          .ancestor(of: find.text(name), matching: find.byType(Container))
          .first,
    );

    final decoration = option.decoration! as BoxDecoration;

    return (decoration.border! as Border).top.color;
  }

  testWidgets('a casual game offers both choices', (tester) async {
    await pump(tester, game(bet: '0'));

    expect(find.text(cg.fpOff), findsOneWidget);
    expect(find.text(cg.fpFull), findsOneWidget);
  });

  testWidgets('a staked game offers both choices', (tester) async {
    await pump(tester, game(bet: '10', recordable: true));

    expect(find.text(cg.fpOff), findsOneWidget);
    expect(find.text(cg.fpFull), findsOneWidget);
    expect(find.text('Required'), findsNothing);
  });

  testWidgets('choosing Off at a stake reports the change', (tester) async {
    Game? updated;

    await pump(
      tester,
      game(bet: '10', recordable: true),
      onUpdated: (next) => updated = next,
    );

    await tester.tap(find.text(cg.fpOff));
    await tester.pump();

    expect(updated?.recordable, isFalse);
  });

  testWidgets('Off at a stake is drawn as chosen', (tester) async {
    // The draft sends `recordable: false`; drawing Recorded as chosen would
    // promise a recording the game will not have. The note stays — it says
    // how a recording would be kept, which is what the choice is about
    // (EG-841).
    await pump(tester, game(bet: '10'));

    expect(borderOf(tester, cg.fpOff), Palette.yellow);
    expect(borderOf(tester, cg.fpFull), isNot(Palette.yellow));
  });

  testWidgets('choosing Full on a free game reports the change', (
    tester,
  ) async {
    Game? updated;

    await pump(tester, game(bet: '0'), onUpdated: (next) => updated = next);

    await tester.tap(find.text(cg.fpFull));
    await tester.pump();

    expect(updated?.recordable, isTrue);
  });

  testWidgets('the note says recordings are kept 30 days', (tester) async {
    await pump(tester, game(bet: '10', recordable: true));

    expect(find.textContaining('kept 30 days'), findsOneWidget);
  });
}
