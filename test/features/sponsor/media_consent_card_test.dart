import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/media_consent_card.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'sponsor_fakes.dart';

/// The question a winner is asked once the event they placed in is over: may
/// the brand that paid for it name them.
///
/// Nothing is pre-agreed and nothing is paid for it, so the card says both. The
/// wording under each row is the server's, never the client's own copy of it.
void main() {
  testWidgets('with no offers the card draws nothing', (tester) async {
    await _pump(tester, FakeSponsorRepository());

    expect(find.byKey(E2eKeys.mediaConsentCard), findsNothing);
    expect(find.textContaining('name you'), findsNothing);
  });

  testWidgets('the card names the brand, the place and both asks', (
    tester,
  ) async {
    await _pump(tester, _repository());

    expect(find.byKey(E2eKeys.mediaConsentCard), findsOneWidget);
    expect(find.text('Let Nordwing name you'), findsOneWidget);
    expect(
      find.text(
        'You placed #2. Nordwing sponsored this event and asks before it '
        'names any winner.',
      ),
      findsOneWidget,
    );
    expect(find.text('Winner badge'), findsOneWidget);
    expect(find.text('Name in media'), findsOneWidget);
    expect(
      find.byKey(E2eKeys.mediaConsentAllow('WINNER_BADGE')),
      findsOneWidget,
    );
    expect(
      find.byKey(E2eKeys.mediaConsentAllow('NAME_IN_MEDIA')),
      findsOneWidget,
    );
    expect(
      find.text(
        "You're not paid for this. You can withdraw at any time in "
        'Settings → Privacy.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('each row can show the server wording, and starts closed', (
    tester,
  ) async {
    await _pump(tester, _repository());

    expect(find.text('Server wording for WINNER_BADGE.'), findsNothing);

    await tester.tap(find.text('Read the wording').first);
    await tester.pump();

    expect(find.text('Server wording for WINNER_BADGE.'), findsOneWidget);
    expect(find.text('Server wording for NAME_IN_MEDIA.'), findsNothing);
  });

  testWidgets('allowing records the grant and shows the row as allowed', (
    tester,
  ) async {
    final repository = _repository();

    await _pump(tester, repository);
    await tester.tap(find.byKey(E2eKeys.mediaConsentAllow('NAME_IN_MEDIA')));
    await tester.pumpAndSettle();

    expect(repository.mediaGrants, [(7, SponsorConsentPurpose.nameInMedia)]);
    expect(find.text('Allowed Oct 3, 2020'), findsOneWidget);
    expect(
      find.byKey(E2eKeys.mediaConsentWithdraw('NAME_IN_MEDIA')),
      findsOneWidget,
    );
    expect(
      find.byKey(E2eKeys.mediaConsentAllow('NAME_IN_MEDIA')),
      findsNothing,
    );
    // The other purpose was not agreed to by agreeing to this one.
    expect(
      find.byKey(E2eKeys.mediaConsentAllow('WINNER_BADGE')),
      findsOneWidget,
    );
  });

  testWidgets('Allow is disabled while its request is in flight', (
    tester,
  ) async {
    final repository = _repository()..holdGrant = Completer<void>();

    await _pump(tester, repository);
    await tester.tap(find.byKey(E2eKeys.mediaConsentAllow('WINNER_BADGE')));
    await tester.pump();

    // A second tap on a disabled button must not send a second grant.
    await tester.tap(
      find.byKey(E2eKeys.mediaConsentAllow('WINNER_BADGE')),
      warnIfMissed: false,
    );
    await tester.pump();

    repository.holdGrant?.complete();
    await tester.pumpAndSettle();

    expect(repository.mediaGrants, hasLength(1));
  });

  testWidgets('a 409 means the grant landed: the offers are read again', (
    tester,
  ) async {
    // Two concurrent first grants hit the server's unique key; the loser is
    // refused, but the agreement is on record and the card must say so.
    final repository = _repository()
      ..failGrantAfterRecording = DioException(
        requestOptions: RequestOptions(),
        response: Response(requestOptions: RequestOptions(), statusCode: 409),
      );

    await _pump(tester, repository);

    final reads = repository.mediaOfferCalls;

    await tester.tap(find.byKey(E2eKeys.mediaConsentAllow('WINNER_BADGE')));
    await tester.pumpAndSettle();

    expect(repository.mediaOfferCalls, greaterThan(reads));
    expect(find.text("Your answer wasn't saved. Try again."), findsNothing);
    expect(
      find.byKey(E2eKeys.mediaConsentWithdraw('WINNER_BADGE')),
      findsOneWidget,
    );
  });

  testWidgets('a failed grant says so and leaves Allow in place', (
    tester,
  ) async {
    final repository = _repository()
      ..failGrantWith = DioException(
        requestOptions: RequestOptions(),
        response: Response(requestOptions: RequestOptions(), statusCode: 500),
      );

    await _pump(tester, repository);
    await tester.tap(find.byKey(E2eKeys.mediaConsentAllow('WINNER_BADGE')));
    await tester.pumpAndSettle();

    expect(find.text("Your answer wasn't saved. Try again."), findsOneWidget);
    expect(
      find.byKey(E2eKeys.mediaConsentAllow('WINNER_BADGE')),
      findsOneWidget,
    );
    expect(repository.mediaGrants, isEmpty);
  });

  testWidgets('withdrawing deletes the consent and offers Allow again', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextMediaOffers = [
        mediaOfferFixture(.winnerBadge, isGranted: true, consentId: 31),
        mediaOfferFixture(.nameInMedia),
      ];

    await _pump(tester, repository);

    expect(find.text('Allowed Oct 3, 2020'), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.mediaConsentWithdraw('WINNER_BADGE')));
    await tester.pumpAndSettle();

    expect(repository.withdrawn, [31]);
    expect(find.text('Allowed Oct 3, 2020'), findsNothing);
    expect(
      find.byKey(E2eKeys.mediaConsentAllow('WINNER_BADGE')),
      findsOneWidget,
    );
  });

  testWidgets('a failed withdrawal says so and keeps the row allowed', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextMediaOffers = [
        mediaOfferFixture(.winnerBadge, isGranted: true, consentId: 31),
      ]
      ..failWithdrawWith = DioException(requestOptions: RequestOptions());

    await _pump(tester, repository);
    await tester.tap(find.byKey(E2eKeys.mediaConsentWithdraw('WINNER_BADGE')));
    await tester.pumpAndSettle();

    expect(
      find.text("Your consent wasn't withdrawn. Try again."),
      findsOneWidget,
    );
    expect(find.text('Allowed Oct 3, 2020'), findsOneWidget);
  });
}

FakeSponsorRepository _repository() => FakeSponsorRepository()
  ..nextMediaOffers = [
    mediaOfferFixture(.winnerBadge),
    mediaOfferFixture(.nameInMedia),
  ];

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository,
) async {
  tester.view.physicalSize = const Size(700, 1600);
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
          home: const Scaffold(
            body: SingleChildScrollView(
              child: MediaConsentCard(tournamentId: 'tourney000001'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}
