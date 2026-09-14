import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_create_dialog.dart';

/// Opens the wizard the way every caller does, and hands back the wizard's own
/// controller so a test can shape the draft behind it while the dialog is up.
///
/// The scope's container is read off the tree rather than built by hand: a
/// container the test owns is disposed under a still-mounted dialog, and the
/// errors that follow a failure then hang the runner.
Future<TournamentCreateController> _open(
  WidgetTester tester, {
  Size surface = const Size(1000, 900),
}) async {
  tester.view.physicalSize = surface;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        // Nobody is signed in, so the sponsor step lists no brands; the brand
        // a test attaches goes straight onto the draft, the way the launch
        // flow attaches one before the wizard opens.
        currentUserProvider.overrideWith((ref) async => null),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showTournamentCreateDialog(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();

  return ProviderScope.containerOf(
    tester.element(find.byType(TournamentCreateDialog)),
  ).read(tournamentCreateControllerProvider.notifier);
}

/// Format → prizes → sponsorship → rules → review.
Future<void> _toReview(WidgetTester tester) async {
  for (final _ in Iterable<int>.generate(4)) {
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }
}

/// The split line that starts with [label]: its own row, with the figure
/// beside it. Anchored to the label because the same number can sit on the
/// CTA and in the review's podium, and neither of those is the split.
Finder _figure(String label, String amount) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Row)).first,
  matching: find.widgetWithText(CoinAmount, amount),
);

void main() {
  testWidgets(
    'the CTA names the whole escrow, and the footer still says who pays what',
    (tester) async {
      // The design's frame reads "Create & deposit ◎1,350" for an 850 fund
      // and a 500 brand contribution: one figure for what creating locks. The
      // organizer pays 850 of it and the brand 500, and the footer keeps
      // saying so — the one number must not hide who is charged.
      final controller = await _open(tester);

      controller
        ..setName('Friday Night Blitz')
        ..setPrizeModel(.funded)
        ..setPrizeFundPlace(0, 500)
        ..setPrizeFundPlace(1, 250)
        ..setPrizeFundPlace(2, 100)
        ..selectSponsorBrand(sponsorId: 42, name: 'NORDWING', accent: '#c9d645')
        ..setSponsorAmount(500);

      await tester.pumpAndSettle();
      await _toReview(tester);

      final cta = find.byType(GoldButton);

      expect(
        find.descendant(of: cta, matching: find.text('Create & deposit')),
        findsOneWidget,
      );
      // Grouped, as the design writes it — the only place a thousands
      // separator appears in the wizard.
      expect(
        find.descendant(of: cta, matching: find.text('1,350')),
        findsOneWidget,
      );
      expect(_figure("You'll deposit", '850'), findsOneWidget);
      expect(_figure('NORDWING adds', '500'), findsOneWidget);
    },
  );

  testWidgets(
    'a brand alone still makes it a deposit, but not the organizer\'s',
    (tester) async {
      // The launch flow's shape: a free event the brand tops up. Creating still
      // locks the brand's money, so the CTA says deposit — but the organizer
      // is not asked for anything, and no line claims they are.
      final controller = await _open(tester);

      controller
        ..setName('Friday Night Blitz')
        ..selectSponsorBrand(sponsorId: 42, name: 'NORDWING')
        ..setSponsorAmount(500);

      await tester.pumpAndSettle();
      await _toReview(tester);

      final cta = find.byType(GoldButton);

      expect(
        find.descendant(of: cta, matching: find.text('Create & deposit')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: cta, matching: find.text('500')),
        findsOneWidget,
      );
      expect(find.text("You'll deposit"), findsNothing);
      expect(_figure('NORDWING adds', '500'), findsOneWidget);
    },
  );

  testWidgets('a narrow footer stacks, and nothing is cut off', (tester) async {
    // Back, both figures and "Create & deposit 1,350" cannot share one line
    // below 500 px of footer. A RenderFlex overflow fails the test, so this
    // pins that the footer stacks rather than clips the amount it exists to
    // show. 800 wide leaves the footer 476 — the narrowest surface the step
    // bodies still fit at in the test font, which is a square per glyph.
    final controller = await _open(tester, surface: const Size(800, 900));

    controller
      ..setName('Friday Night Blitz')
      ..setPrizeModel(.funded)
      ..setPrizeFundPlace(0, 600)
      ..setPrizeFundPlace(1, 250)
      ..selectSponsorBrand(sponsorId: 42, name: 'NORDWING', accent: '#c9d645')
      ..setSponsorAmount(500);

    await tester.pumpAndSettle();
    await _toReview(tester);

    expect(
      find.descendant(
        of: find.byType(GoldButton),
        matching: find.text('1,350'),
      ),
      findsOneWidget,
    );
    expect(_figure("You'll deposit", '850'), findsOneWidget);
    expect(_figure('NORDWING adds', '500'), findsOneWidget);
    // Stacked: the CTA sits above Back rather than beside it.
    expect(
      tester.getTopLeft(find.byType(GoldButton)).dy,
      lessThan(tester.getTopLeft(find.widgetWithText(GhostButton, 'Back')).dy),
    );
  });

  testWidgets('nothing in escrow is a plain create', (tester) async {
    final controller = await _open(tester);

    controller.setName('Friday Night Blitz');

    await tester.pumpAndSettle();
    await _toReview(tester);

    expect(
      find.descendant(
        of: find.byType(GoldButton),
        matching: find.text('Create tournament'),
      ),
      findsOneWidget,
    );
    expect(find.text('Create & deposit'), findsNothing);
    expect(find.text("You'll deposit"), findsNothing);
    expect(find.textContaining(' adds'), findsNothing);
  });
}
