import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/whole_words_text.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// The create-game "Game type" picker (EG-886).
///
/// It was an inline list under the selector: four of nine variants showed with
/// no hint of the rest, the names broke mid-word in the narrow column, and the
/// Side box beside it stretched into a tall empty box while the list was open.
/// Now the closed selector names the variant and how many others there are,
/// and opens a panel of cards on a wide screen or a bottom sheet on a phone.
void main() {
  const screens = [
    Size(1440, 900),
    Size(1024, 768),
    // iPhone 17 Pro, and the narrowest phone the panel must serve (SE height).
    Size(402, 874),
    Size(375, 667),
  ];

  const others = '8 more variants';

  for (final screen in screens) {
    final isPhone = screen.width < 700;
    final pickerKey = isPhone
        ? E2eKeys.gameVariantSheet
        : E2eKeys.gameVariantPanel;

    group('at ${screen.width.toInt()} wide', () {
      testWidgets('the closed selector names the variant and how many others '
          'there are', (tester) async {
        await _pumpSection(tester, screen);

        final select = find.byKey(E2eKeys.gameVariantSelect);

        expect(
          find.descendant(of: select, matching: find.text('Classic Chess')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: select, matching: find.text(others)),
          findsOneWidget,
        );
      });

      testWidgets('opening it reaches every offered variant without moving '
          'the side box', (tester) async {
        await _pumpSection(tester, screen);

        final side = find.byKey(const ValueKey('create-game-side'));
        final sideBefore = tester.getSize(side);

        await tester.tap(find.byKey(E2eKeys.gameVariantSelect));
        await tester.pumpAndSettle();

        expect(find.byKey(pickerKey), findsOneWidget);
        expect(find.text('Game type · 9 variants'), findsOneWidget);
        expect(find.text('Popular'), findsOneWidget);
        expect(tester.getSize(side), sideBefore);

        for (final variant in gameVariantsInPickerOrder) {
          final option = find.byKey(E2eKeys.gameVariantOption(variant.name));

          await tester.ensureVisible(option);
          await tester.pumpAndSettle();

          expect(option.hitTestable(), findsOneWidget, reason: variant.name);

          // Nothing runs off the side — the sheet never scrolls sideways.
          final rect = tester.getRect(option);

          expect(rect.left, greaterThanOrEqualTo(0), reason: variant.name);
          expect(
            rect.right,
            lessThanOrEqualTo(screen.width),
            reason: variant.name,
          );
        }

        final guide = find.text('What are these variants?');

        await tester.ensureVisible(guide);
        await tester.pumpAndSettle();

        expect(guide.hitTestable(), findsOneWidget);
      });

      testWidgets('picking a variant closes the picker and the selector shows '
          'it', (tester) async {
        await _pumpSection(tester, screen);

        await tester.tap(find.byKey(E2eKeys.gameVariantSelect));
        await tester.pumpAndSettle();

        final racing = find.byKey(
          E2eKeys.gameVariantOption(GameVariant.racingKings.name),
        );

        await tester.ensureVisible(racing);
        await tester.pumpAndSettle();
        await tester.tap(racing);
        await tester.pumpAndSettle();

        final select = find.byKey(E2eKeys.gameVariantSelect);

        expect(find.byKey(pickerKey), findsNothing);
        expect(
          find.descendant(of: select, matching: find.text('Racing Kings')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: select, matching: find.text(others)),
          findsOneWidget,
        );
      });

      testWidgets('only classic and antichess say the computer plays them', (
        tester,
      ) async {
        await _pumpSection(tester, screen);

        await tester.tap(find.byKey(E2eKeys.gameVariantSelect));
        await tester.pumpAndSettle();

        for (final variant in gameVariantsInPickerOrder) {
          final option = find.byKey(E2eKeys.gameVariantOption(variant.name));

          await tester.ensureVisible(option);
          await tester.pumpAndSettle();

          final isBotVariant = variant == .classic || variant == .antiChess;

          expect(
            find.descendant(of: option, matching: find.text('Bot available')),
            isBotVariant ? findsOneWidget : findsNothing,
            reason: variant.name,
          );
        }
      });
    });
  }

  testWidgets('a name wider than its box shrinks rather than breaking a word', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: Align(
          alignment: .topLeft,
          child: SizedBox(
            width: 60,
            child: WholeWordsText(
              'Классические шахматы',
              style: AppText.bodyStrong,
            ),
          ),
        ),
      ),
    );

    final paragraph = tester.renderObject<RenderParagraph>(
      find.byType(RichText),
    );

    final lineTops = paragraph
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 20),
        )
        .map((box) => box.top)
        .toSet();

    // Two words, two lines: neither word is split across a line.
    expect(lineTops, hasLength(2));
  });
}

Future<void> _pumpSection(WidgetTester tester, Size screen) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: .topCenter,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                // The create form is a ~386 wide rail on a desktop and the
                // whole width, less the gutters, on a phone.
                width: math.min(screen.width - 32, 386),
                child: HookBuilder(
                  builder: (context) {
                    final game = useState(Game.smartDefaults());

                    return ModeAndSideSection(
                      game: game.value,
                      onGameUpdated: (value) => game.value = value,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}
