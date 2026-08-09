import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Every dialog in the app is a rounded navy card with no outline.
///
/// Most of them spell that shape out themselves, which is why the theme's own
/// default — a 4px box with a 2px yellow border — went unnoticed for so long:
/// it only ever showed on the dialogs that *didn't* set `shape`, so the old
/// chrome survived by being invisible everywhere it was specified. Asserting
/// the inherited shape is what catches the next one.
void main() {
  group('the global dialog theme', () {
    testWidgets('is rounded and unbordered', (tester) async {
      final shape = darkTheme.dialogTheme.shape;

      expect(shape, isA<RoundedRectangleBorder>());

      final rounded = shape! as RoundedRectangleBorder;

      expect(
        rounded.borderRadius,
        AppRadii.brXl,
        reason: 'dialogs share one corner radius — see AppRadii.brXl',
      );
      expect(
        rounded.side,
        BorderSide.none,
        reason:
            'the old chrome outlined dialogs in 2px yellow; nothing in the app '
            'looks like that any more',
      );
    });

    testWidgets('a bare AlertDialog inherits it', (tester) async {
      // The tournament organizer's cancel confirmation is exactly this: an
      // AlertDialog that sets a background and nothing else.
      await _pumpDialog(
        tester,
        const AlertDialog(
          backgroundColor: Palette.navy1,
          title: Text('Cancel this tournament?'),
        ),
      );

      expect(_shapeOf(tester, find.byType(AlertDialog)), _canonicalShape);
    });

    testWidgets('a bare Dialog inherits it', (tester) async {
      // And this is the fair-play rules sheet, which sets an insetPadding but
      // no shape.
      await _pumpDialog(
        tester,
        const Dialog(
          backgroundColor: Palette.navy1,
          insetPadding: EdgeInsets.all(20),
          child: SizedBox(height: 80),
        ),
      );

      expect(_shapeOf(tester, find.byType(Dialog)), _canonicalShape);
    });
  });
}

const _canonicalShape = RoundedRectangleBorder(borderRadius: AppRadii.brXl);

/// The shape the [Material] under a dialog actually paints with — the resolved
/// value, not the one the call site asked for.
ShapeBorder? _shapeOf(WidgetTester tester, Finder dialog) => tester
    .widgetList<Material>(
      find.descendant(of: dialog, matching: find.byType(Material)),
    )
    .first
    .shape;

Future<void> _pumpDialog(WidgetTester tester, Widget dialog) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: darkTheme,
      home: Scaffold(backgroundColor: Palette.navy1, body: dialog),
    ),
  );

  await tester.pumpAndSettle();
}
