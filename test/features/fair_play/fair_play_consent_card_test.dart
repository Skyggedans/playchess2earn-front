import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/fair_play/application/fair_play_consent_provider.dart';
import 'package:playchess2earn/src/features/fair_play/domain/entities/fair_play_consent.dart';
import 'package:playchess2earn/src/features/fair_play/integration/widgets.dart';

import '../../support/fair_play_consent_fixture.dart';

final _t = AppLocale.en.buildSync().fairPlay.settings;

Future<void> _pump(
  WidgetTester tester,
  FakeFairPlayConsentRepository repository, {
  double width = 900,
}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: SingleChildScrollView(child: FairPlayConsentCard()),
        ),
      ),
      GoRoute(
        path: '/fair-play',
        builder: (_, _) => const Scaffold(body: Text('fair-play-page')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        fairPlayConsentRepositoryProvider.overrideWithValue(repository),
      ],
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
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a player who never agreed is told they will be asked first', (
    tester,
  ) async {
    await _pump(tester, FakeFairPlayConsentRepository());

    expect(find.text(_t.title), findsOneWidget);
    expect(find.text(_t.none), findsOneWidget);
    expect(find.text(_t.withdraw), findsNothing);
  });

  testWidgets('a consent shows when it was given and to which version', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeFairPlayConsentRepository(initial: consentedFixture),
    );

    expect(find.textContaining('Nov 24, 2026'), findsOneWidget);
    expect(find.textContaining('version 1'), findsOneWidget);
    expect(find.text(_t.withdraw), findsOneWidget);
    expect(find.text(_t.withdrawNote), findsOneWidget);
  });

  testWidgets('withdrawing deletes the consent and says paid modes are '
      'closed until asked again', (tester) async {
    final repository = FakeFairPlayConsentRepository(initial: consentedFixture);

    await _pump(tester, repository);
    await tester.tap(find.text(_t.withdraw));
    await tester.pumpAndSettle();

    expect(repository.withdrawals, [FairPlayConsentScope.proctoring]);
    expect(find.text(_t.none), findsOneWidget);
    expect(find.text(_t.withdraw), findsNothing);
  });

  testWidgets('a withdrawal that failed says so and keeps the consent shown', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeFairPlayConsentRepository(
        initial: consentedFixture,
        writeFailure: Exception('500'),
      ),
    );

    await tester.tap(find.text(_t.withdraw));
    await tester.pumpAndSettle();

    expect(find.text(_t.withdrawFailed), findsOneWidget);
    expect(find.text(_t.withdraw), findsOneWidget);
  });

  testWidgets('a consent to an earlier version says it will be asked again', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeFairPlayConsentRepository(
        initial: FairPlayConsent(
          currentVersion: 2,
          proctoring: FairPlayGrant(
            version: 1,
            grantedAt: DateTime(2026, 11, 24),
          ),
        ),
      ),
    );

    expect(find.text(_t.outdated), findsOneWidget);
  });

  testWidgets('a record that cannot be read says so', (tester) async {
    await _pump(
      tester,
      FakeFairPlayConsentRepository(readFailure: Exception('offline')),
    );

    expect(find.text(_t.loadFailed), findsOneWidget);
  });

  testWidgets('the card leads to the fair-play page', (tester) async {
    await _pump(tester, FakeFairPlayConsentRepository());

    await tester.tap(find.text(_t.link));
    await tester.pumpAndSettle();

    expect(find.text('fair-play-page'), findsOneWidget);
  });

  testWidgets('fits a 390 phone', (tester) async {
    await _pump(
      tester,
      FakeFairPlayConsentRepository(initial: consentedFixture),
      width: 390,
    );

    expect(tester.takeException(), isNull);
  });
}
