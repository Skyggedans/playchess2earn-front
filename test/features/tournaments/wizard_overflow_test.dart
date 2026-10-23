import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_create_dialog.dart';

/// The create wizard, walked end to end at every width the product draws it
/// at: not one of its five steps may overflow.
///
/// The wizard overflowed for months without anyone seeing it (EG-406). The app
/// eagerly starts `talkerProvider`, which takes `FlutterError.onError` for
/// itself and does not chain to the handler it replaced — so in a test an
/// overflow is printed by Talker and the test passes regardless. Every test
/// here runs on a plain Talker, which leaves the binding's handler alone, so
/// the overflow fails the test that drew it.
///
/// The widths are the ladder's rungs plus the two the dialog itself turns on:
/// it is capped at 940 and inset by 24 a side, and collapses the 240px rail
/// into a strip once that box is down to [Breakpoints.phone] — so a 768px
/// window is the last one drawn with a rail beside the step.
void main() {
  const widths = <double>[
    1400,
    1180,
    1024,
    1000,
    940,
    900,
    860,
    800,
    768,
    720,
    600,
    560,
    460,
    390,
  ];

  late ProviderContainer container;

  setUp(
    () => container = ProviderContainer(
      overrides: [
        talkerProvider.overrideWithValue(createTalker()),
        // Nobody is signed in, so the sponsorship step lists no brands of its
        // own; the brand the draft carries is the one the launch flow attaches
        // before the wizard opens.
        currentUserProvider.overrideWith((ref) async => null),
      ],
    ),
  );
  tearDown(() => container.dispose());

  /// The wizard, open on its first step, with the design frame's draft behind
  /// it: a funded field of 850 that a brand tops up by 500. That draft is the
  /// widest the wizard gets — both halves of the review's split are drawn, and
  /// the CTA names the whole 1,350.
  Future<void> open(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width, 2400);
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

    container.read(tournamentCreateControllerProvider.notifier)
      ..setName('Friday Night Blitz')
      ..setPrizeModel(.funded)
      ..setPrizeFundPlace(0, 500)
      ..setPrizeFundPlace(1, 250)
      ..setPrizeFundPlace(2, 100)
      ..selectSponsorBrand(sponsorId: 42, name: 'NORDWING', accent: '#c9d645')
      ..setSponsorAmount(500);

    await tester.pumpAndSettle();
  }

  for (final width in widths) {
    testWidgets('every step fits a ${width.toInt()}px window', (tester) async {
      await open(tester, width);

      expect(
        tester.takeException(),
        isNull,
        reason: 'the format step overflowed at $width',
      );

      for (final step in const ['prizes', 'sponsorship', 'rules', 'review']) {
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(
          tester.takeException(),
          isNull,
          reason: 'the $step step overflowed at $width',
        );
      }
    });
  }
}
