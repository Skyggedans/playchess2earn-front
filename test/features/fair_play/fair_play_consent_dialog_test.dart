import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/fair_play/application/fair_play_consent_provider.dart';
import 'package:playchess2earn/src/features/fair_play/domain/entities/fair_play_consent.dart';
import 'package:playchess2earn/src/features/fair_play/integration/fair_play_consent_adapter.dart';

import '../../support/fair_play_consent_fixture.dart';

final _t = AppLocale.en.buildSync().fairPlay.consent;

/// What the gate answered, once it has.
class _Outcome {
  bool? isAllowed;
}

/// A page whose one button runs the paid-entry gate, under a real router so
/// the dialog's link has somewhere to go.
Future<_Outcome> _pump(
  WidgetTester tester,
  FakeFairPlayConsentRepository repository,
) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final outcome = _Outcome();

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () async =>
                  outcome.isAllowed = await ensurePaidPlayConsent(context, ref),
              child: const Text('enter'),
            ),
          ),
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

  await tester.tap(find.text('enter'));
  await tester.pumpAndSettle();

  return outcome;
}

/// Whether the Accept button — the dialog's gold one — takes taps.
bool _isAcceptEnabled(WidgetTester tester) =>
    tester
        .widget<GestureDetector>(
          find
              .descendant(
                of: find.byType(GoldButton),
                matching: find.byType(GestureDetector),
              )
              .first,
        )
        .onTap !=
    null;

void main() {
  testWidgets('a player who already agreed goes straight in', (tester) async {
    final outcome = await _pump(
      tester,
      FakeFairPlayConsentRepository(initial: consentedFixture),
    );

    expect(find.text(_t.title), findsNothing);
    expect(outcome.isAllowed, isTrue);
  });

  testWidgets('a player who never agreed is asked first', (tester) async {
    final outcome = await _pump(tester, FakeFairPlayConsentRepository());

    expect(find.text(_t.title), findsOneWidget);
    expect(find.text(_t.telemetry), findsOneWidget);
    expect(find.text(_t.timing), findsOneWidget);
    expect(find.text(_t.payouts), findsOneWidget);
    expect(find.text(_t.refusal), findsOneWidget);
    expect(outcome.isAllowed, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Accept stays off until the box is ticked, and the box starts '
      'unticked', (tester) async {
    await _pump(tester, FakeFairPlayConsentRepository());

    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    expect(_isAcceptEnabled(tester), isFalse);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    expect(_isAcceptEnabled(tester), isTrue);
  });

  testWidgets('Accept records consent to the version shown, then lets the '
      'player in', (tester) async {
    final repository = FakeFairPlayConsentRepository();
    final outcome = await _pump(tester, repository);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text(_t.accept));
    await tester.pumpAndSettle();

    expect(repository.grants.single.$2, 1);
    expect(repository.grants.single.$1.name, 'proctoring');
    expect(find.text(_t.title), findsNothing);
    expect(outcome.isAllowed, isTrue);
  });

  testWidgets('Not now records nothing and keeps the player out', (
    tester,
  ) async {
    final repository = FakeFairPlayConsentRepository();
    final outcome = await _pump(tester, repository);

    await tester.tap(find.text(_t.notNow));
    await tester.pumpAndSettle();

    expect(repository.grants, isEmpty);
    expect(outcome.isAllowed, isFalse);
  });

  testWidgets('a consent that could not be saved says so and stays open', (
    tester,
  ) async {
    final outcome = await _pump(
      tester,
      FakeFairPlayConsentRepository(writeFailure: Exception('500')),
    );

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text(_t.accept));
    await tester.pumpAndSettle();

    expect(find.text(_t.failed), findsOneWidget);
    expect(find.text(_t.title), findsOneWidget);
    expect(outcome.isAllowed, isNull);
  });

  testWidgets('the link leads to the fair-play page', (tester) async {
    final outcome = await _pump(tester, FakeFairPlayConsentRepository());

    await tester.tap(find.text(_t.readMore));
    await tester.pumpAndSettle();

    expect(find.text('fair-play-page'), findsOneWidget);
    expect(find.text(_t.title), findsNothing);
    expect(outcome.isAllowed, isFalse);
  });

  testWidgets('a record that cannot be read leaves the call to the server', (
    tester,
  ) async {
    // The server refuses a paid start without consent anyway; a client that
    // locked a consenting player out over a failed read would be worse.
    final outcome = await _pump(
      tester,
      FakeFairPlayConsentRepository(readFailure: Exception('offline')),
    );

    expect(find.text(_t.title), findsNothing);
    expect(outcome.isAllowed, isTrue);
  });

  test('version 1 claims only what is live: no camera, microphone, screen '
      'or arena', () {
    // Those arrive with version 2 (EG-820). A consent text that named them
    // now would be a promise about a service that does not exist.
    final copy = [
      _t.title,
      _t.lede,
      _t.telemetry,
      _t.timing,
      _t.payouts,
      _t.refusal,
      _t.agree,
    ].join(' ').toLowerCase();

    for (final word in ['camera', 'microphone', 'screen', 'video', 'arena']) {
      expect(copy, isNot(contains(word)), reason: word);
    }
  });

  testWidgets('terms that changed while the dialog was open are shown anew, '
      'unticked, before anything is agreed to', (tester) async {
    // The server answers a grant of a version that is no longer current with
    // a 409: consent has to be to the text the player actually read.
    final repository = FakeFairPlayConsentRepository(
      writeFailure: DioException(
        requestOptions: RequestOptions(),
        response: Response(requestOptions: RequestOptions(), statusCode: 409),
      ),
    );
    final outcome = await _pump(tester, repository);

    expect(find.text(_t.version(version: 1)), findsOneWidget);

    repository.consent = const FairPlayConsent(currentVersion: 2);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text(_t.accept));
    await tester.pumpAndSettle();

    expect(find.text(_t.changed), findsOneWidget);
    expect(find.text(_t.version(version: 2)), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    expect(_isAcceptEnabled(tester), isFalse);
    expect(outcome.isAllowed, isNull);
  });
}
