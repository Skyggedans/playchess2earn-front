import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

import 'contrast.dart';

/// Text a user typed has to be legible on the surface it sits on.
///
/// This keeps coming back. Material resolves a field's entered text to
/// `textTheme.bodyLarge`, which is easy to set from the wrong half of the
/// palette — it once read from the background swatch, putting dark ink on the
/// navy fill, and every field that did not pass its own `style:` came out
/// invisible. Nothing failed; it just could not be read.
///
/// The assertion is contrast rather than a specific colour, because the
/// requirement is legibility, not a hex value. Any palette change that keeps
/// text readable passes.
void main() {
  group('the global input theme', () {
    testWidgets('renders typed text legibly on the field fill', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: const Scaffold(
            backgroundColor: Palette.navy1,
            body: TextField(controller: null),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Friday Night Blitz');
      await tester.pump();

      final editable = tester.widget<EditableText>(find.byType(EditableText));
      final ink = editable.style.color!;
      final fill = over(
        darkTheme.inputDecorationTheme.fillColor!,
        Palette.navy1,
      );

      expect(
        contrast(ink, fill),
        greaterThanOrEqualTo(minimumContrast),
        reason:
            'typed text $ink is not readable on the input fill $fill — check '
            'textTheme.bodyLarge in dark_theme.dart',
      );
    });

    testWidgets('renders the hint legibly, and dimmer than typed text', (
      tester,
    ) async {
      // A hint that matches the typed text is a hint people mistake for a
      // value; one that vanishes into the fill is no hint at all.
      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: const Scaffold(
            backgroundColor: Palette.navy1,
            body: TextField(decoration: InputDecoration(hintText: 'e.g. name')),
          ),
        ),
      );

      final hint = darkTheme.inputDecorationTheme.hintStyle!.color!;
      final typed = darkTheme.textTheme.bodyLarge!.color!;
      final fill = over(
        darkTheme.inputDecorationTheme.fillColor!,
        Palette.navy1,
      );

      expect(
        contrast(hint, fill),
        greaterThanOrEqualTo(minimumLargeTextContrast),
      );
      expect(contrast(hint, fill), lessThan(contrast(typed, fill)));
    });

    testWidgets('a field with no explicit style matches one that sets it', (
      tester,
    ) async {
      // Most fields in the app pass `style:` by hand. A bare one has to land in
      // the same place, or every new form starts out unreadable until someone
      // notices.
      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            backgroundColor: Palette.navy1,
            body: Column(
              children: [
                const TextField(key: Key('bare')),
                TextField(
                  key: const Key('styled'),
                  style: AppText.body.copyWith(
                    fontSize: 15,
                    color: Palette.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final bare = tester
          .widgetList<EditableText>(find.byType(EditableText))
          .first;
      final styled = tester
          .widgetList<EditableText>(find.byType(EditableText))
          .last;

      expect(bare.style.color, styled.style.color);
      expect(bare.style.fontSize, styled.style.fontSize);
    });
  });
}
