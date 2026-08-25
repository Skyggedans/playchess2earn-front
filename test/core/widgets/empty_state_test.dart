import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: darkTheme,
      home: Scaffold(body: child),
    ),
  );
}

/// The style the widget actually resolved for [text], as painted.
TextStyle _styleOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!;

void main() {
  testWidgets('says what is missing, and nothing else is required', (
    tester,
  ) async {
    await _pump(tester, const EmptyState(title: 'No games yet'));

    expect(find.text('No games yet'), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('carries a reason and a way out when given them', (tester) async {
    var didTap = false;

    await _pump(
      tester,
      EmptyState(
        title: 'No games yet',
        subtitle: 'Play your first and it lands here.',
        icon: Icons.hourglass_empty_rounded,
        action: GhostButton(
          onPressed: () => didTap = true,
          child: const Text('Find a game'),
        ),
      ),
    );

    expect(find.text('Play your first and it lands here.'), findsOneWidget);
    expect(find.byIcon(Icons.hourglass_empty_rounded), findsOneWidget);

    await tester.tap(find.text('Find a game'));

    expect(didTap, isTrue);
  });

  group('the three sizes', () {
    testWidgets('line is the muted caption, with no illustration', (
      tester,
    ) async {
      await _pump(
        tester,
        const EmptyState.line('Nothing here', subtitle: 'Yet.'),
      );

      expect(_styleOf(tester, 'Nothing here').color, Palette.inkDim);
      expect(find.byType(Icon), findsNothing);
      expect(find.byType(GlyphBadge), findsNothing);
    });

    /// The line size is a caption inside somebody else's card. Growing an icon
    /// there would push the card open.
    testWidgets('line ignores an icon even if one is passed', (tester) async {
      await _pump(
        tester,
        const EmptyState(
          title: 'Nothing here',
          icon: Icons.inbox_outlined,
          size: .line,
        ),
      );

      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('compact draws a bare glyph', (tester) async {
      await _pump(
        tester,
        const EmptyState(title: 'Nothing here', icon: Icons.inbox_outlined),
      );

      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
      expect(find.byType(GlyphBadge), findsNothing);
    });

    testWidgets('full promotes the glyph into a badge', (tester) async {
      await _pump(
        tester,
        const EmptyState(
          title: 'Nothing here',
          icon: Icons.inbox_outlined,
          size: .full,
        ),
      );

      expect(find.byType(GlyphBadge), findsOneWidget);
    });

    testWidgets('the title grows louder with the size', (tester) async {
      await _pump(tester, const EmptyState(title: 'A', size: .line));

      final line = _styleOf(tester, 'A').fontSize;

      await _pump(tester, const EmptyState(title: 'A'));

      final compact = _styleOf(tester, 'A').fontSize;

      await _pump(tester, const EmptyState(title: 'A', size: .full));

      final full = _styleOf(tester, 'A').fontSize;

      expect(full, greaterThan(compact!));
      expect(compact, greaterThanOrEqualTo(line!));
    });
  });

  testWidgets('a custom badge wins over the icon', (tester) async {
    await _pump(
      tester,
      const EmptyState(
        title: 'Nothing here',
        icon: Icons.inbox_outlined,
        badge: SizedBox(key: Key('custom'), width: 40, height: 40),
        size: .full,
      ),
    );

    expect(find.byKey(const Key('custom')), findsOneWidget);
    expect(find.byIcon(Icons.inbox_outlined), findsNothing);
    expect(find.byType(GlyphBadge), findsNothing);
  });

  testWidgets('a footnote is uppercased under the action', (tester) async {
    await _pump(
      tester,
      const EmptyState(title: 'Nothing here', footnote: 'Step one'),
    );

    expect(find.text('STEP ONE'), findsOneWidget);
  });

  testWidgets('start alignment left-aligns the text', (tester) async {
    await _pump(
      tester,
      const EmptyState(
        title: 'Nothing here',
        subtitle: 'Reason',
        alignment: .start,
      ),
    );

    expect(
      tester.widget<Text>(find.text('Nothing here')).textAlign,
      TextAlign.start,
    );
    expect(
      tester.widget<Column>(find.byType(Column).first).crossAxisAlignment,
      CrossAxisAlignment.start,
    );
  });
}
