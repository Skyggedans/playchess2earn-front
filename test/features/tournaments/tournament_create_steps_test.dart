import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_create_dialog.dart';

/// Opens the wizard from a page of its own, the way every caller does, so the
/// steps it reports are the ones a page behind the modal would hear.
Future<void> _open(
  WidgetTester tester, {
  required ValueChanged<TournamentWizardStep> onStepChanged,
}) async {
  tester.view.physicalSize = const Size(1000, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showTournamentCreateDialog(
                  context,
                  onStepChanged: onStepChanged,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Future<void> _nameTheEvent(WidgetTester tester) async {
  final name = find
      .descendant(
        of: find.byType(TournamentCreateDialog),
        matching: find.byType(TextFormField),
      )
      .first;

  await tester.enterText(name, 'Friday Night Blitz');
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the caller hears the first step the moment the wizard opens', (
    tester,
  ) async {
    // A page drawing a rail of its own behind the modal has to move off its
    // own step as soon as the wizard is up, not after the organizer's first
    // click inside it.
    final steps = <TournamentWizardStep>[];

    await _open(tester, onStepChanged: steps.add);

    expect(steps, <TournamentWizardStep>[.format]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('and every step after it, forwards and back', (tester) async {
    final steps = <TournamentWizardStep>[];

    await _open(tester, onStepChanged: steps.add);
    await _nameTheEvent(tester);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(steps, <TournamentWizardStep>[.format, .prizes]);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(steps, <TournamentWizardStep>[.format, .prizes, .format]);
  });

  testWidgets('a caller with no interest in the steps is not told', (
    tester,
  ) async {
    // The default: the lobby and the profile open the wizard with nothing
    // behind it to keep in step.
    await tester.pumpWidget(
      ProviderScope(
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showTournamentCreateDialog(context),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byType(TournamentCreateDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
