import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/home/presentation/pages/home_page.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [currentUserProvider.overrideWith((ref) async => null)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: HomePage()),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _tapToggle(WidgetTester tester, String label) async {
  final finder = find.text(label);

  await tester.ensureVisible(finder);
  await tester.pump();

  await tester.tap(finder);
  await tester.pump();
}

void main() {
  final marketing = t.home.marketing;

  testWidgets('starts on the full page, with the pitch in place', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.byType(WhyPlayBlock), findsOneWidget);
    expect(find.byType(StatsBlock), findsOneWidget);
    expect(find.byType(MissionBlock), findsOneWidget);
    expect(find.text(marketing.showLess), findsOneWidget);
  });

  testWidgets('minimizing drops the marketing blocks', (tester) async {
    await _pump(tester);

    await _tapToggle(tester, marketing.showLess);

    expect(find.byType(WhyPlayBlock), findsNothing);
    expect(find.byType(MissionBlock), findsNothing);
  });

  testWidgets('live games, performance and the footer survive minimizing', (
    tester,
  ) async {
    // None of them is marketing: one is live content, one is the viewer's own
    // results, and the last is navigation and legal links. The performance
    // block used to be folded away with the pitch, which put a player's own
    // money behind a "hide the intro" switch.
    await _pump(tester);

    await _tapToggle(tester, marketing.showLess);

    expect(find.byType(LiveBlock), findsOneWidget);
    expect(find.byType(StatsBlock), findsOneWidget);
    expect(find.byType(FooterBlock), findsOneWidget);
  });

  testWidgets('the toggle brings the pitch back', (tester) async {
    await _pump(tester);

    await _tapToggle(tester, marketing.showLess);
    await _tapToggle(tester, marketing.showMore);

    expect(find.byType(WhyPlayBlock), findsOneWidget);
    expect(find.byType(MissionBlock), findsOneWidget);
  });
}
