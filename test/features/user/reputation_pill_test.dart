import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

/// This column used to be a fair-play pill hardcoded to `10/10`. It now shows
/// the creator's real trust score, and explains the band behind it.
Future<void> _pump(WidgetTester tester, int? reputation) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: Center(child: ReputationPill(reputation: reputation)),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('shows the real score', (tester) async {
    await _pump(tester, 92);

    expect(find.text('92'), findsOneWidget);
    expect(find.text('10/10'), findsNothing);
  });

  testWidgets('a missing score reads as unknown rather than perfect', (
    tester,
  ) async {
    await _pump(tester, null);

    expect(find.text('—'), findsOneWidget);

    await tester.tap(find.text('—'));
    await tester.pump();

    expect(find.text(t.user.reputationPill.footnote), findsNothing);
  });

  testWidgets('tapping explains the band, and says what it is not', (
    tester,
  ) async {
    await _pump(tester, 92);

    await tester.tap(find.text('92'));
    await tester.pump();

    expect(
      find.text(
        t.user.reputationPill.heading(
          score: 92,
          band: t.user.profile.reputation.bandExcellent,
        ),
      ),
      findsOneWidget,
    );

    // The fair-play engine's output is never public; the card must not imply
    // otherwise.
    expect(find.text(t.user.reputationPill.footnote), findsOneWidget);
  });

  testWidgets('a tap outside closes the card', (tester) async {
    await _pump(tester, 92);

    await tester.tap(find.text('92'));
    await tester.pump();

    expect(find.text(t.user.reputationPill.footnote), findsOneWidget);

    await tester.tapAt(const Offset(20, 20));
    await tester.pump();

    expect(find.text(t.user.reputationPill.footnote), findsNothing);
  });
}
