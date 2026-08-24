import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/player_hover_card.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/player_preview.dart';

import 'players_fixtures.dart';

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: Center(
            child: PlayerHoverCard(
              player: player(),
              child: const Text('winged004'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// A pointer that stays on screen between moves, the way a real mouse does.
Future<TestGesture> _hover(WidgetTester tester, Finder target) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);

  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);

  await tester.pump();
  await gesture.moveTo(tester.getCenter(target));
  await tester.pump();

  return gesture;
}

void main() {
  // Without the delay, running the pointer down the table flashes a card per
  // row — so "hovered" alone must not be enough to show one.
  testWidgets('the card waits for the pointer to actually rest', (
    tester,
  ) async {
    await _pump(tester);
    await _hover(tester, find.text('winged004'));

    expect(find.byType(PlayerPreview), findsNothing);

    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(PlayerPreview), findsOneWidget);
  });

  testWidgets('leaving before the delay never opens the card at all', (
    tester,
  ) async {
    await _pump(tester);

    final gesture = await _hover(tester, find.text('winged004'));

    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveTo(const Offset(5, 5));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(PlayerPreview), findsNothing);
  });

  testWidgets('the card closes when the pointer leaves', (tester) async {
    await _pump(tester);

    final gesture = await _hover(tester, find.text('winged004'));

    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(PlayerPreview), findsOneWidget);

    await gesture.moveTo(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.byType(PlayerPreview), findsNothing);
  });

  testWidgets('the anchor is rendered whether or not the card is open', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('winged004'), findsOneWidget);
    expect(find.byType(PlayerPreview), findsNothing);
  });
}
