import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_steps.dart';

/// The recording note in the wizard's rules step ends in "How it works"
/// (tour-create.jsx): an organizer turning on recording should be able to read
/// what it means for the players before they impose it.
void main() {
  testWidgets('the recording note links to the fair-play explanation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [currentUserProvider.overrideWith((ref) async => null)],
    );

    addTearDown(container.dispose);

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(
            body: SingleChildScrollView(child: WizardRulesStep()),
          ),
        ),
        GoRoute(
          path: '/fair-play',
          builder: (_, _) => const Scaffold(body: Text('fair play page')),
        ),
      ],
    );

    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(
          child: MaterialApp.router(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            routerConfig: router,
          ),
        ),
      ),
    );

    await tester.pump();

    // No note, so no link, while recording is off.
    expect(find.text('How it works'), findsNothing);

    container
        .read(tournamentCreateControllerProvider.notifier)
        .setRecordingMode(.full);

    await tester.pump();

    final link = find.text('How it works');

    expect(link, findsOneWidget);

    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(find.text('fair play page'), findsOneWidget);
  });
}
