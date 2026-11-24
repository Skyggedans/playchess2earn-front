import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/create_game_form.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(700, 1600);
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
          home: Scaffold(
            body: SingleChildScrollView(
              child: CreateGameForm(balance: 500, onAddFunds: (_) {}),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('opens expanded, with every setting on screen', (tester) async {
    await _pump(tester);

    expect(find.byType(TimeControlSection), findsOneWidget);
    expect(find.byType(OpponentRatingSection), findsOneWidget);
  });

  testWidgets('the head folds the settings away but keeps the action', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text(t.home.cg.title));
    await tester.pump();

    expect(find.byType(TimeControlSection), findsNothing);
    expect(find.byType(OpponentRatingSection), findsNothing);
    expect(find.byType(BalanceAndStakeSection), findsNothing);

    // Collapsing must never hide the primary action or what it will post.
    expect(find.byType(StartGameSection), findsOneWidget);
    expect(find.text(t.home.cg.start), findsOneWidget);
    expect(find.textContaining('3+0'), findsOneWidget);
  });

  testWidgets('the hint says which of the two forms is on screen', (
    tester,
  ) async {
    // `design/home-form.jsx:83` swaps the sentence with the form: "Smart
    // defaults · tweak below" is an instruction that only makes sense while
    // there is something below to tweak.
    await _pump(tester);

    expect(find.text(t.home.cg.allOptions), findsOneWidget);
    expect(find.text(t.home.cg.smartDefaults), findsNothing);

    await tester.tap(find.text(t.home.cg.title));
    await tester.pump();

    expect(find.text(t.home.cg.smartDefaults), findsOneWidget);
    expect(find.text(t.home.cg.allOptions), findsNothing);
  });

  testWidgets('the head expands it again', (tester) async {
    await _pump(tester);

    await tester.tap(find.text(t.home.cg.title));
    await tester.pump();

    await tester.tap(find.text(t.home.cg.title));
    await tester.pump();

    expect(find.byType(TimeControlSection), findsOneWidget);
  });
}
