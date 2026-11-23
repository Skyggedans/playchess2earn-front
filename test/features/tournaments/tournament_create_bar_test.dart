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
            // The wizard laid out at the surface under test: the footer, not
            // the dialog route, is what these tests are about — and on this
            // Flutter (3.44) a routed dialog is laid out against the host
            // window rather than the view the test sets.
            body: Center(
              child: SizedBox(
                width: surface.width,
                height: surface.height,
                child: const TournamentCreateDialog(),
              ),
            ),
          ),
        ),
      ),
    ),
  );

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

/// The footer's content box: the nearest [LayoutBuilder] above the CTA is
/// the one that picks the footer's layout, and it fills the bar inside its
/// padding.
Rect _footer(WidgetTester tester) => tester.getRect(
  find
      .ancestor(
        of: find.byType(GoldButton),
        matching: find.byType(LayoutBuilder),
      )
      .first,
);

/// [part] is laid out inside [bounds], not past an edge and clipped. An
/// overflow is only logged in this harness (the app's talker takes over
/// [FlutterError.onError] while it is alive), so containment is asserted on
/// the geometry rather than left to the overflow error.
void _expectInside(WidgetTester tester, Finder part, Rect bounds) {
  final rect = tester.getRect(part);

  expect(
    bounds.expandToInclude(rect),
    bounds,
    reason: '$part is laid out past the footer',
  );
}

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
      final ctaAmount = find.descendant(
        of: cta,
        matching: find.widgetWithText(CoinAmount, '1,350'),
      );

      final organizer = _figure("You'll deposit", '850');
      final brand = _figure('NORDWING adds', '500');

      expect(
        find.descendant(of: cta, matching: find.text('Create & deposit')),
        findsOneWidget,
      );
      // Grouped, as the design writes it — the only place a thousands
      // separator appears in the wizard.
      expect(ctaAmount, findsOneWidget);
      expect(organizer, findsOneWidget);
      expect(brand, findsOneWidget);

      // Said, and shown: the figures may take a second line beside the
      // buttons, but none of them is laid out past the footer.
      final footer = _footer(tester);

      for (final part in [ctaAmount, organizer, brand]) {
        _expectInside(tester, part, footer);
      }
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
    // below 500 px of footer, so the footer stacks them — and every part of
    // it, the amount it exists to show first, is laid out inside the footer
    // rather than past an edge and clipped. 800 wide leaves the footer 476 —
    // the narrowest surface the step bodies still fit at in the test font,
    // which is a square per glyph.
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

    final cta = find.byType(GoldButton);
    final ctaAmount = find.descendant(
      of: cta,
      matching: find.widgetWithText(CoinAmount, '1,350'),
    );

    final back = find.widgetWithText(GhostButton, 'Back');
    final organizer = _figure("You'll deposit", '850');
    final brand = _figure('NORDWING adds', '500');

    expect(ctaAmount, findsOneWidget);
    expect(organizer, findsOneWidget);
    expect(brand, findsOneWidget);
    // Stacked: the CTA sits above Back rather than beside it.
    expect(tester.getTopLeft(cta).dy, lessThan(tester.getTopLeft(back).dy));

    final footer = _footer(tester);

    for (final part in [ctaAmount, organizer, brand, back]) {
      _expectInside(tester, part, footer);
    }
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
