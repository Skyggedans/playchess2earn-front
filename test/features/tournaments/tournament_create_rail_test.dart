import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_logo.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_create_dialog.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// The wizard's rail: one rung per step, the sponsorship rung marked optional,
/// and painted in the brand's accent once a sponsor is attached.
///
/// The design highlights the sponsorship frame with a lime ◆ and the word
/// "optional": an organizer who has no brand must be able to see, from the
/// rail alone, that the step is not a gate.
void main() {
  late ProviderContainer container;

  // A plain talker, so a framework error such as an overflow reaches the test
  // binding and fails the test instead of being printed and swallowed.
  setUp(
    () => container = ProviderContainer(
      overrides: [talkerProvider.overrideWithValue(createTalker())],
    ),
  );
  tearDown(() => container.dispose());

  TournamentCreateController controller() =>
      container.read(tournamentCreateControllerProvider.notifier);

  Future<void> open(
    WidgetTester tester, {
    double width = 1000,
    double height = 800,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: Scaffold(
              // The wizard laid out at the width under test. These tests are
              // about the rail, not about the dialog route — and on this
              // Flutter (3.44) a routed dialog is laid out against the host
              // window rather than the view the test sets.
              body: Center(
                child: SizedBox(
                  width: width,
                  height: height,
                  child: const TournamentCreateDialog(),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  /// A [Text] and nothing else: `find.text` also matches the format step's
  /// number fields, whose editable "3" is not a rung.
  Finder label(String text) =>
      find.byWidgetPredicate((widget) => widget is Text && widget.data == text);

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(label(text)).style?.color;

  testWidgets('the rail fits a short window without an overflow', (
    tester,
  ) async {
    await open(tester, height: 600);

    expect(tester.takeException(), isNull);
    expect(label(t.tournaments.wizard.steps.review), findsOneWidget);
  });

  testWidgets('a wide fallback font cannot push the wordmark out of its slot', (
    tester,
  ) async {
    // Where Google Fonts do not load the wordmark is set in a wider face; a
    // text scale stands in for it, in the 196 px the rail leaves the logo.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [routerProvider.overrideWith((ref) => GoRouter(routes: []))],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: const Scaffold(
                body: Align(
                  alignment: .topLeft,
                  child: SizedBox(width: 196, child: MainLogo()),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(MainLogo)).width, lessThanOrEqualTo(196));
  });

  testWidgets('the rail lists every wizard step but the created screen', (
    tester,
  ) async {
    await open(tester);

    final steps = t.tournaments.wizard.steps;

    final labels = [
      steps.format,
      steps.prizes,
      steps.sponsorship,
      steps.rules,
      steps.review,
    ];

    for (final label in labels) {
      expect(find.text(label), findsOneWidget, reason: '$label is missing');
    }

    final tops = labels
        .map((label) => tester.getTopLeft(find.text(label)).dy)
        .toList();

    expect(tops, orderedEquals(tops.toList()..sort()));

    // Five rungs, numbered: the created screen is not one of them.
    for (final number in ['1', '2', '3', '4', '5']) {
      expect(label(number), findsOneWidget);
    }

    expect(label('6'), findsNothing);
  });

  testWidgets('the sponsorship rung says it is optional', (tester) async {
    await open(tester);

    expect(find.text(t.tournaments.wizard.steps.optional), findsOneWidget);
    expect(find.text('◆'), findsOneWidget);

    // Unclaimed, the marker is as quiet as the caption.
    expect(colorOf(tester, '◆'), Palette.inkDim);

    // The caption sits on the sponsorship rung, not on any other.
    final marker = tester.getTopLeft(find.text('◆')).dy;
    final rung = tester.getTopLeft(
      find.text(t.tournaments.wizard.steps.sponsorship),
    );

    expect((marker - rung.dy).abs(), lessThan(4));
  });

  testWidgets('an attached brand paints its rung in the accent', (
    tester,
  ) async {
    await open(tester);

    controller().selectSponsorBrand(
      sponsorId: 42,
      name: 'NORDWING',
      accent: '#c9d645',
    );
    await tester.pumpAndSettle();

    final accent = sponsorAccent('#c9d645');

    expect(colorOf(tester, '◆'), accent);
    // The rung's number takes the accent as well — the step is not current,
    // so without the brand it would be the faint upcoming grey.
    expect(colorOf(tester, '3'), accent);
    expect(colorOf(tester, '2'), Palette.inkFaint);

    controller().clearSponsor();
    await tester.pumpAndSettle();

    expect(colorOf(tester, '◆'), Palette.inkDim);
    expect(colorOf(tester, '3'), Palette.inkFaint);
  });

  testWidgets('a dark accent keeps the rung readable', (tester) async {
    // The rail is navy, and a brand may bring a navy of its own: the ring's
    // wash keeps the brand, the number and the marker take the ink that
    // reads there — as the lobby tag and the hero band already do.
    await open(tester);

    controller().selectSponsorBrand(
      sponsorId: 42,
      name: 'NORDWING',
      accent: '#1f3a8a',
    );
    await tester.pumpAndSettle();

    final accent = sponsorAccent('#1f3a8a');
    final ink = inkOn(Palette.navy2);

    expect(colorOf(tester, '◆'), ink);
    expect(colorOf(tester, '3'), ink);
    expect(colorOf(tester, '3'), isNot(accent));

    final ring = tester.widget<Container>(
      find.ancestor(of: label('3'), matching: find.byType(Container)).first,
    );

    expect(
      (ring.decoration! as BoxDecoration).color,
      accent.withValues(alpha: 0.16),
    );
  });

  testWidgets('the phone strip marks the optional rung from any step', (
    tester,
  ) async {
    // The strip names only the step you are on, but the ◆ is not a label: an
    // organizer on the first step can still see which rung is not a gate.
    //
    // At the dialog's phone rung rather than at a phone's 390: the strip is
    // the same either way, and the format step's time-control row — not the
    // rail's — still overflows a true phone width. This harness sets the view
    // itself, so the width is a logical one and the rung is already that.
    await open(tester, width: Breakpoints.phone);

    final steps = t.tournaments.wizard.steps;

    expect(find.text(steps.format), findsOneWidget);
    expect(find.text(steps.sponsorship), findsNothing);
    expect(find.text(steps.optional), findsNothing);
    expect(find.text('◆'), findsOneWidget);
  });

  testWidgets('a credited brand paints the rung in the house gold', (
    tester,
  ) async {
    // A credit-only sponsor has no kit: its accent is null and the rung is
    // still highlighted, in the gold the hero falls back to.
    await open(tester);

    controller().setSponsorCredit('Acme');
    await tester.pumpAndSettle();

    expect(colorOf(tester, '◆'), sponsorAccent(null));
    expect(colorOf(tester, '3'), sponsorAccent(null));
  });
}
