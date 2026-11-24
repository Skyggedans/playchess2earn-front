import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/time_control_bits.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

import '../../support/pump_at.dart';

/// The timed card reads as one sentence before it is a control: what the clock
/// is and what speed that makes it, then a stepper per number with its unit
/// beside it, then the presets (EG-840).
Future<void> _pump(
  WidgetTester tester, {
  double width = 1280,
  int minutes = 3,
  int seconds = 0,
}) => pumpAtWidth(
  tester,
  width,
  SingleChildScrollView(
    child: TimeControlSection(
      game: Game.defaults().copyWith(
        time: Duration(minutes: minutes),
        timeIncrement: Duration(seconds: seconds),
        timeLimit: .limited,
      ),
      onGameUpdated: (_) {},
    ),
  ),
  scope: (shell) => ProviderScope(child: shell),
);

void main() {
  final cg = AppLocale.en.buildSync().home.cg;
  final rating = AppLocale.en.buildSync().game.gameRating;

  testWidgets('the card says the clock and its speed in one line', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('3 min + 0 s · ${rating.blitz}'), findsOneWidget);

    // The speed is plain text in the sentence now, not a pill beside it.
    expect(find.byType(SpeedBadge), findsNothing);
  });

  testWidgets('the summary follows the clock into another speed', (
    tester,
  ) async {
    await _pump(tester, minutes: 1, seconds: 1);

    expect(find.text('1 min + 1 s · ${rating.bullet}'), findsOneWidget);
  });

  testWidgets('each unit stands beside its numeral, not under it', (
    tester,
  ) async {
    await _pump(tester);

    final fields = find.byType(TextField);

    expect(fields, findsNWidgets(2));

    for (final (index, unit) in [(0, cg.minUnit), (1, cg.secUnit)]) {
      final field = tester.getRect(fields.at(index));
      final label = tester.getRect(
        find.descendant(
          of: find.ancestor(of: fields.at(index), matching: find.byType(Row)),
          matching: find.text(unit),
        ),
      );

      expect(label.left, greaterThanOrEqualTo(field.right), reason: unit);
      expect(label.top, lessThan(field.bottom), reason: unit);
      expect(label.bottom, greaterThan(field.top), reason: unit);
    }
  });

  testWidgets('the numeral is set in the presets\' face, not the display one', (
    tester,
  ) async {
    await _pump(tester);

    final numeral = tester.widget<TextField>(find.byType(TextField).first);
    final chip = tester.widget<Text>(find.text('3+0'));

    expect(numeral.style?.fontFamily, chip.style?.fontFamily);
  });

  testWidgets('No limit is one line in sentence case', (tester) async {
    await _pump(tester);

    expect(cg.noLimit, isNot(contains('\n')));
    expect(find.text(cg.noLimit), findsOneWidget);

    final glyph = tester.getRect(find.text('∞'));
    final label = tester.getRect(find.text(cg.noLimit));

    expect(label.left, greaterThan(glyph.right));
    expect((label.center.dy - glyph.center.dy).abs(), lessThan(8));
  });

  for (final language in AppLocale.values) {
    test(
      '${language.languageCode} No limit carries no forced line break',
      () async {
        // The other locales are deferred libraries: `build` loads one,
        // `buildSync` only reads one already loaded.
        final translations = await language.build();

        expect(translations.home.cg.noLimit, isNot(contains('\n')));
      },
    );
  }

  for (final width in const [360.0, 390.0]) {
    testWidgets('the card fits a ${width.toInt()} phone', (tester) async {
      await _pump(tester, width: width, minutes: 180, seconds: 60);

      expect(tester.takeException(), isNull);

      final card = tester.getRect(find.byType(TimeControlSection));

      for (final field in find.byType(TextField).evaluate()) {
        final rect = tester.getRect(find.byWidget(field.widget));

        expect(rect.right, lessThanOrEqualTo(card.right));
      }
    });
  }
}
