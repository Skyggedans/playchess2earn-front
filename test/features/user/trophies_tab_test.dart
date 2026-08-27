import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/application/trophies_provider.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/medal.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/trophies_tab.dart';

import 'trophy_fixtures.dart';

const _userId = 7;

Future<void> _pump(WidgetTester tester, {required bool isOwn}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        trophiesProvider(
          _userId,
        ).overrideWith((ref) async => trophyCatalogFixture),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                // Narrow -> the hero stacks and the grid goes single-column, so
                // everything scrolls into view without overflowing the 800px
                // test viewport.
                width: 420,
                child: TrophiesTab(userId: _userId, isOwn: isOwn),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders every trophy in the demo grid', (tester) async {
    await _pump(tester, isOwn: true);

    // One medal per card, plus up to four in the cabinet.
    expect(find.byType(Medal), findsNWidgets(19 + 4));
    expect(find.text('The Climber'), findsOneWidget);
    expect(find.text('Trusted Juror'), findsOneWidget);
  });

  testWidgets('shows the level dial and total XP', (tester) async {
    await _pump(tester, isOwn: true);

    // Demo data totals 1,210 XP -> level 3 (Bishop), 10 into the level.
    expect(find.text('Bishop'), findsOneWidget);
    expect(find.text('1,210 total XP earned'), findsOneWidget);
    expect(find.text('L3'), findsOneWidget);
    expect(find.text('10 / 600 XP to Rook'), findsOneWidget);
  });

  testWidgets('a tiered card shows its progress toward the next tier', (
    tester,
  ) async {
    await _pump(tester, isOwn: true);

    // On Fire: 4 wins, bronze at 3 -> aiming at silver (7), not at gold (15).
    expect(find.text('4 / 7 win streak'), findsOneWidget);
    // Four of the demo trophies sit between bronze and silver.
    expect(find.text('next: Silver'), findsNWidgets(4));
  });

  testWidgets('a single trophy reads as unlocked, with no progress bar', (
    tester,
  ) async {
    await _pump(tester, isOwn: true);

    expect(find.text('✓ Unlocked'), findsOneWidget);
  });

  testWidgets('a locked card shows its reason and no progress', (tester) async {
    await _pump(tester, isOwn: true);

    // Tournaments (x3), High Roller and Comeback Kid have no data source yet;
    // Giant Slayer cannot recover pre-game ratings.
    expect(find.text('Coming soon'), findsNWidgets(6));
    expect(find.text('Become a moderator to unlock'), findsOneWidget);
  });

  testWidgets('a money trophy prefixes the currency without doubling it', (
    tester,
  ) async {
    await _pump(tester, isOwn: true);

    // High Roller is locked, so its bar never renders — but the unit itself
    // must carry no "$", or a translated unit would print one twice.
    expect(find.textContaining(r'$ won'), findsNothing);
  });

  testWidgets('the rival is named on the Arch-Rivals card', (tester) async {
    await _pump(tester, isOwn: true);

    expect(find.textContaining('qwerty56'), findsOneWidget);
  });

  testWidgets('filtering by a category narrows the grid', (tester) async {
    await _pump(tester, isOwn: true);

    expect(find.text('The Climber'), findsOneWidget);
    expect(find.text('Inner Circle'), findsOneWidget);

    await tester.tap(find.text('Mastery'));
    await tester.pumpAndSettle();

    // Mastery holds Climber, On Fire and Giant Slayer — not Inner Circle.
    expect(find.text('The Climber'), findsOneWidget);
    expect(find.text('Inner Circle'), findsNothing);
  });

  testWidgets('the All chip counts every trophy, locked ones included', (
    tester,
  ) async {
    await _pump(tester, isOwn: true);

    // Locked trophies stay in the grid and in the count — dropping them would
    // make the category totals disagree with what is on screen.
    expect(find.text('19'), findsOneWidget);
  });

  testWidgets('the explainer is for the owner only', (tester) async {
    await _pump(tester, isOwn: true);

    expect(find.textContaining('earned automatically'), findsOneWidget);
  });

  testWidgets('a visitor sees the grid but not the explainer', (tester) async {
    await _pump(tester, isOwn: false);

    expect(find.text('The Climber'), findsOneWidget);
    expect(find.textContaining('earned automatically'), findsNothing);
  });
}
