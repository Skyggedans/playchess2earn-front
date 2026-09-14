import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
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

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  TournamentCreateController controller() =>
      container.read(tournamentCreateControllerProvider.notifier);

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 800);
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
  }

  /// A [Text] and nothing else: `find.text` also matches the format step's
  /// number fields, whose editable "3" is not a rung.
  Finder label(String text) =>
      find.byWidgetPredicate((widget) => widget is Text && widget.data == text);

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(label(text)).style?.color;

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
