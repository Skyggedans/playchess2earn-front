import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/integration/blocks.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'sponsor_fakes.dart';

/// Phase 6: the only place on the platform where personal data is handed to a
/// third party for money, so the things asserted here are the mitigations.
///
/// Nothing is pre-agreed. The wording shown is the server's, verbatim, because
/// that exact text is what the record stores. The fields that leave are named
/// one by one rather than as a purpose word. Withdrawal is one click from
/// Settings months later, it keeps the row, and it says out loud that it takes
/// nothing back that was already paid.
void main() {
  testWidgets('the offer names the brand, the fields, and the wording used', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = [_consentClaim]
      ..nextConsentOffer = const ConsentOffer(
        missionId: 10,
        sponsorName: 'NORDWING',
        shares: 'email,nickname',
        text: 'NORDWING would like to send you its newsletter.',
        textVersion: '2026-08-24',
      );

    await _pumpCard(tester, repository);

    await tester.tap(find.text('See what is asked'));
    await tester.pumpAndSettle();

    expect(find.textContaining('NORDWING'), findsWidgets);
    // The enumerated fields. "Marketing" is not something anybody can
    // meaningfully agree to.
    expect(find.text('email,nickname'), findsOneWidget);
    expect(find.textContaining('2026-08-24'), findsOneWidget);
    // Nothing has been agreed to by opening it.
    expect(repository.granted, isEmpty);
  });

  testWidgets('declining records nothing', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = [_consentClaim]
      ..nextConsentOffer = const ConsentOffer(missionId: 10);

    await _pumpCard(tester, repository);

    await tester.tap(find.text('See what is asked'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect(repository.granted, isEmpty);
  });

  testWidgets('agreeing is a deliberate act and is recorded once', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextClaims = [_consentClaim]
      ..nextConsentOffer = const ConsentOffer(missionId: 10);

    await _pumpCard(tester, repository);

    await tester.tap(find.text('See what is asked'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('I agree'));
    await tester.pumpAndSettle();

    expect(repository.granted, [10]);
  });

  testWidgets('Settings lists what was agreed to, and the way out', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextConsents = [
        SponsorConsent(
          id: 4,
          sponsorName: 'NORDWING',
          shares: 'email,nickname',
          grantedAt: DateTime(2026, 8, 1),
        ),
      ];

    await _pumpConsents(tester, repository);

    expect(find.text('NORDWING'), findsOneWidget);
    expect(find.textContaining('email,nickname'), findsOneWidget);
    expect(
      find.textContaining(
        "doesn't take back any reward a mission has already paid",
      ),
      findsOneWidget,
    );
    expect(find.text('Withdraw'), findsOneWidget);
  });

  testWidgets('withdrawing keeps the row and drops the button', (tester) async {
    // Deleting the row would destroy the evidence that consent was ever given,
    // which is the opposite of what the record is for.
    final repository = FakeSponsorRepository()
      ..nextConsents = [
        SponsorConsent(
          id: 4,
          sponsorName: 'NORDWING',
          shares: 'email,nickname',
          grantedAt: DateTime(2026, 8, 1),
        ),
      ];

    await _pumpConsents(tester, repository);

    await tester.tap(find.text('Withdraw'));
    await tester.pumpAndSettle();

    expect(repository.withdrawn, [4]);
    expect(find.text('NORDWING'), findsOneWidget);
    expect(find.textContaining('Withdrawn'), findsOneWidget);
    expect(find.text('Withdraw'), findsNothing);
  });

  testWidgets('Settings labels a winner badge and a name in media', (
    tester,
  ) async {
    // These two are given after an event, not earned by a mission, but they are
    // withdrawn from the same place and with the same button.
    final repository = FakeSponsorRepository()
      ..nextConsents = [
        SponsorConsent(
          id: 5,
          sponsorName: 'NORDWING',
          purpose: 'WINNER_BADGE',
          shares: 'nickname,avatar,placing',
          grantedAt: DateTime(2026, 8, 1),
        ),
        SponsorConsent(
          id: 6,
          sponsorName: 'NORDWING',
          purpose: 'NAME_IN_MEDIA',
          shares: 'nickname,placing',
          grantedAt: DateTime(2026, 8, 1),
        ),
      ];

    await _pumpConsents(tester, repository);

    expect(find.text('Winner badge'), findsOneWidget);
    expect(find.text('Name in media'), findsOneWidget);
    expect(find.text('Withdraw'), findsNWidgets(2));

    await tester.tap(find.text('Withdraw').last);
    await tester.pumpAndSettle();

    expect(repository.withdrawn, [6]);
  });

  testWidgets('nothing agreed to renders no card at all', (tester) async {
    // A card explaining an empty list would advertise the feature in the one
    // place it should not be advertised.
    await _pumpConsents(tester, FakeSponsorRepository());

    expect(find.text('Sponsor consents'), findsNothing);
  });
}

const _consentClaim = MissionClaim(
  claimId: 1,
  missionId: 10,
  template: .newsletterOptIn,
  state: .active,
  category: 'BRAND',
  progress: 0,
  threshold: 1,
  rewardAmount: 3,
  fundLeft: 30,
  fundTotal: 60,
  needsConsent: true,
);

Future<void> _pumpCard(WidgetTester tester, FakeSponsorRepository repository) =>
    _pump(tester, repository, const MissionCardBlock());

Future<void> _pumpConsents(
  WidgetTester tester,
  FakeSponsorRepository repository,
) => _pump(tester, repository, const SponsorConsentsBlock());

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository,
  Widget child,
) async {
  tester.view.physicalSize = const Size(700, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => repository),
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 1, nickname: 'player'),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}
