import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/pages/brand_launch_page.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/launch_stepper.dart';

import 'sponsor_fakes.dart';

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository, {
  Size surface = const Size(1000, 2400),
}) async {
  tester.view.physicalSize = surface;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: BrandLaunchPage(slug: 'nordwing')),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the rail shows all seven steps, starting on the brand', (
    tester,
  ) async {
    // Five of the seven are the ordinary create wizard; the rail is drawn so
    // the design's storyboard reads true without inventing wizard steps.
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(
        heldBy: 'm.lindqvist',
        isMoneyEnabled: true,
        minEventBoost: 50,
        maxEventBoost: 25000,
      );

    await _pump(tester, repository);

    expect(find.byType(LaunchStepper), findsOneWidget);
    expect(find.text('Brand & budget'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);
  });

  testWidgets(
    'a contribution below the brand floor is refused before the wizard',
    (tester) async {
      final repository = FakeSponsorRepository()
        ..nextBudget = const BrandBudget(
          heldBy: 'm.lindqvist',
          isMoneyEnabled: true,
          minEventBoost: 50,
          maxEventBoost: 25000,
        );

      await _pump(tester, repository);

      await tester.enterText(find.byType(TextFormField), '10');
      await tester.tap(find.text('Continue to the wizard'));
      await tester.pumpAndSettle();

      expect(find.textContaining('starts at 50'), findsOneWidget);
    },
  );

  testWidgets('a contribution above the brand ceiling is refused too', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(
        heldBy: 'm.lindqvist',
        isMoneyEnabled: true,
        minEventBoost: 50,
        maxEventBoost: 500,
      );

    await _pump(tester, repository);

    await tester.enterText(find.byType(TextFormField), '900');
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('cannot contribute more than 500'),
      findsOneWidget,
    );
  });

  testWidgets('a brand nobody is billing cannot start a launch at all', (
    tester,
  ) async {
    // The wizard would refuse it at the end; refusing here says why.
    final repository = FakeSponsorRepository()
      ..nextBrand = brandFixture(members: const [])
      ..nextBudget = const BrandBudget(isMoneyEnabled: true);

    await _pump(tester, repository);

    expect(find.textContaining('Nobody is set to be billed'), findsOneWidget);

    // Behaviour, not the widget's internals: tapping opens nothing.
    await tester.tap(find.text('Continue to the wizard'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Continue to the wizard'), findsOneWidget);
  });

  testWidgets('a brand that cannot spend is told so', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextBrand = brandFixture(status: .pendingReview)
      ..nextBudget = const BrandBudget(
        heldBy: 'm.lindqvist',
        isMoneyEnabled: true,
      );

    await _pump(tester, repository);

    expect(find.textContaining('cannot fund an event yet'), findsOneWidget);
  });

  testWidgets('with brand money off the pre-flight says nothing is escrowed', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextBudget = const BrandBudget(heldBy: 'm.lindqvist');

    await _pump(tester, repository);

    expect(find.textContaining('switched off here'), findsOneWidget);
  });
}
