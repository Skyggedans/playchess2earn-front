import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

import '../../support/bundled_fonts.dart';
import '../../support/pump_at.dart';
import '../../support/whole_words.dart';

/// The Fair-play pair at a phone's width (EG-826): Off's "No recording" broke
/// as "No rec" over "ording", and Full's REC chip was clipped at its edge. The
/// chip is gone (EG-841); what the recorded choice captures is words now, and
/// they must fit just the same.
void main() {
  setUpAll(loadBundledFonts);

  final cg = t.home.cg;

  Future<void> pump(WidgetTester tester, double width, {Locale? locale}) =>
      pumpAtWidth(
        tester,
        width,
        // The form's own column: the page's gutters, the card's padding, and
        // never wider than the rail it sits in on a desktop.
        PageContent(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: FairPlaySection(
                  game: Game.defaults().copyWith(
                    bet: Money.fromNum(10, isoCode: 'USDT'),
                    recordable: true,
                  ),
                  onGameUpdated: (_) {},
                  isScreenCapable: true,
                ),
              ),
            ),
          ),
        ),
        locale: locale,
      );

  /// The option card [label] is drawn in.
  Rect optionOf(WidgetTester tester, String label) => tester.getRect(
    find.ancestor(of: find.text(label), matching: find.byType(Container)).last,
  );

  for (final width in [390.0, 320.0, 1440.0]) {
    testWidgets('at $width "${cg.fpOffSub}" breaks only between words', (
      tester,
    ) async {
      await pump(tester, width);

      expect(tester.takeException(), isNull);
      expectWholeWords(tester, find.text(cg.fpOffSub));
      expectWholeWords(tester, find.text(cg.fpOff));
      expectWholeWords(tester, find.text(cg.fpFull));
    });

    testWidgets('at $width what Recorded captures sits whole in its card', (
      tester,
    ) async {
      await pump(tester, width);

      final caps = find.text('Camera, screen and microphone');
      final card = optionOf(tester, 'Recorded');
      final capsRect = tester.getRect(caps);

      expect(capsRect.left, greaterThanOrEqualTo(card.left));
      expect(capsRect.right, lessThanOrEqualTo(card.right));
      expectWholeWords(tester, caps);
    });
  }

  testWidgets('right to left at 390 the pair still fits', (tester) async {
    await pump(tester, 390, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
  });
}
