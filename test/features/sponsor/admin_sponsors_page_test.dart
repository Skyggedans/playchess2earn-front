import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_admin_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/pages/admin_sponsors_page.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'sponsor_admin_fakes.dart';

/// The first admin page in the app. What it owes: nobody else ever sees it
/// (the server refuses them too, but a page that drew itself and then failed
/// would still tell a player it exists), a click is an action the server took
/// rather than a row the client hid, and a refusal is the server's own words.
void main() {
  testWidgets('a player who is not an administrator gets the not-found page', (
    tester,
  ) async {
    final repository = FakeSponsorAdminRepository()
      ..brands = [pendingBrandFixture()];

    await _pump(tester, repository, isAdmin: false);

    expect(find.byType(NotFoundPage), findsOneWidget);
    expect(find.text('SKYBET'), findsNothing);
    // Nothing was even asked: the queue is not fetched for someone who may not
    // read it.
    expect(repository.brandReads, 0);
    expect(repository.quizReads, 0);
  });

  testWidgets('a brand in the queue shows what a reviewer decides on', (
    tester,
  ) async {
    final repository = FakeSponsorAdminRepository()
      ..brands = [pendingBrandFixture()];

    await _pump(tester, repository);

    expect(find.text('Brands waiting for review'), findsOneWidget);
    expect(find.text('SKYBET'), findsOneWidget);
    expect(find.text('Betting'), findsOneWidget);
    expect(find.text('submitted Oct 12, 2026'), findsOneWidget);
    expect(find.text('2 members'), findsOneWidget);
    expect(find.byKey(E2eKeys.adminSponsorsBrandVerify('skybet')), findsOne);
    expect(find.byKey(E2eKeys.adminSponsorsBrandReject('skybet')), findsOne);
  });

  testWidgets('a brand with no recorded submission shows no date', (
    tester,
  ) async {
    final repository = FakeSponsorAdminRepository()
      ..brands = [
        const SponsorPendingBrand(slug: 'skybet', name: 'SKYBET', members: 1),
      ];

    await _pump(tester, repository);

    expect(find.textContaining('submitted'), findsNothing);
  });

  testWidgets('verifying a brand takes its row out of the queue', (
    tester,
  ) async {
    final repository = FakeSponsorAdminRepository()
      ..brands = [
        pendingBrandFixture(),
        pendingBrandFixture(slug: 'acme', name: 'ACME'),
      ];

    await _pump(tester, repository);

    await tester.tap(find.byKey(E2eKeys.adminSponsorsBrandVerify('skybet')));
    await tester.pumpAndSettle();

    expect(repository.verified, ['skybet']);
    expect(find.text('SKYBET'), findsNothing);
    expect(find.text('ACME'), findsOneWidget);
    // Read again after the action, not edited in place.
    expect(repository.brandReads, 2);
  });

  testWidgets('rejecting a brand sends the reason typed in the dialog', (
    tester,
  ) async {
    final repository = FakeSponsorAdminRepository()
      ..brands = [pendingBrandFixture()];

    await _pump(tester, repository);

    await tester.tap(find.byKey(E2eKeys.adminSponsorsBrandReject('skybet')));
    await tester.pumpAndSettle();

    expect(find.text('Reason (kept in the audit log)'), findsOneWidget);

    await tester.enterText(
      find.byKey(E2eKeys.adminSponsorsRejectText),
      'Not a licensed operator',
    );
    await tester.tap(find.byKey(E2eKeys.adminSponsorsRejectConfirm));
    await tester.pumpAndSettle();

    expect(repository.rejectedBrands, [('skybet', 'Not a licensed operator')]);
    expect(find.text('SKYBET'), findsNothing);
    expect(find.text('Reason (kept in the audit log)'), findsNothing);
  });

  testWidgets('a reason is capped at 400 characters', (tester) async {
    final repository = FakeSponsorAdminRepository()
      ..brands = [pendingBrandFixture()];

    await _pump(tester, repository);

    await tester.tap(find.byKey(E2eKeys.adminSponsorsBrandReject('skybet')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(E2eKeys.adminSponsorsRejectText),
      'x' * 450,
    );
    await tester.tap(find.byKey(E2eKeys.adminSponsorsRejectConfirm));
    await tester.pumpAndSettle();

    expect(repository.rejectedBrands.single.$2, hasLength(400));
  });

  testWidgets('rejecting with nothing typed sends no reason at all', (
    tester,
  ) async {
    final repository = FakeSponsorAdminRepository()
      ..brands = [pendingBrandFixture()];

    await _pump(tester, repository);

    await tester.tap(find.byKey(E2eKeys.adminSponsorsBrandReject('skybet')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(E2eKeys.adminSponsorsRejectConfirm));
    await tester.pumpAndSettle();

    expect(repository.rejectedBrands, [('skybet', null)]);
  });

  testWidgets('a quiz shows its brand, its questions and the right answer', (
    tester,
  ) async {
    final repository = FakeSponsorAdminRepository()
      ..quizzes = [pendingQuizFixture()];

    await _pump(tester, repository);

    expect(find.text('Quizzes waiting for review'), findsOneWidget);
    expect(find.text('NORDWING'), findsOneWidget);
    expect(find.text('About Nordwing'), findsOneWidget);
    expect(find.text('Where does it fly?'), findsOneWidget);
    expect(find.text('Nowhere'), findsOneWidget);
    expect(find.text('Scandinavia'), findsOneWidget);

    // The correct option is marked, and only that one.
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(_rowOf('Scandinavia', Icons.check_circle_rounded), findsOneWidget);
    expect(_rowOf('Nowhere', Icons.check_circle_rounded), findsNothing);
  });

  testWidgets('approving a quiz takes it out of the queue', (tester) async {
    final repository = FakeSponsorAdminRepository()
      ..quizzes = [pendingQuizFixture(), pendingQuizFixture(missionId: 32)];

    await _pump(tester, repository);

    await tester.tap(find.byKey(E2eKeys.adminSponsorsQuizApprove(31)));
    await tester.pumpAndSettle();

    expect(repository.approved, [31]);
    expect(find.byKey(E2eKeys.adminSponsorsQuizApprove(31)), findsNothing);
    expect(find.byKey(E2eKeys.adminSponsorsQuizApprove(32)), findsOneWidget);
  });

  testWidgets('rejecting a quiz sends the note for the brand', (tester) async {
    final repository = FakeSponsorAdminRepository()
      ..quizzes = [pendingQuizFixture()];

    await _pump(tester, repository);

    await tester.tap(find.byKey(E2eKeys.adminSponsorsQuizReject(31)));
    await tester.pumpAndSettle();

    expect(find.text('Note for the brand'), findsOneWidget);

    await tester.enterText(
      find.byKey(E2eKeys.adminSponsorsRejectText),
      'The second question has two right answers',
    );
    await tester.tap(find.byKey(E2eKeys.adminSponsorsRejectConfirm));
    await tester.pumpAndSettle();

    expect(repository.rejectedQuizzes, [
      (31, 'The second question has two right answers'),
    ]);
    expect(find.text('About Nordwing'), findsNothing);
  });

  testWidgets('an empty queue says nothing is waiting, in both sections', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorAdminRepository());

    expect(find.byKey(E2eKeys.adminSponsorsEmptyBrands), findsOneWidget);
    expect(find.byKey(E2eKeys.adminSponsorsEmptyQuizzes), findsOneWidget);
    expect(find.text('Nothing waiting for review.'), findsNWidgets(2));
  });

  testWidgets('acting on the last row leaves the empty message', (
    tester,
  ) async {
    final repository = FakeSponsorAdminRepository()
      ..brands = [pendingBrandFixture()];

    await _pump(tester, repository);

    expect(find.byKey(E2eKeys.adminSponsorsEmptyBrands), findsNothing);

    await tester.tap(find.byKey(E2eKeys.adminSponsorsBrandVerify('skybet')));
    await tester.pumpAndSettle();

    expect(find.byKey(E2eKeys.adminSponsorsEmptyBrands), findsOneWidget);
  });

  testWidgets('a refused action shows the server\'s own message', (
    tester,
  ) async {
    final repository = FakeSponsorAdminRepository()
      ..brands = [pendingBrandFixture()]
      ..failWriteNext = _refusal('The brand has no billing member yet.');

    await _pump(tester, repository);

    await tester.tap(find.byKey(E2eKeys.adminSponsorsBrandVerify('skybet')));
    await tester.pumpAndSettle();

    expect(find.text('The brand has no billing member yet.'), findsOneWidget);
    // Still waiting: it was not verified.
    expect(find.text('SKYBET'), findsOneWidget);
  });

  testWidgets('a failed load says so, and Retry reads the queue again', (
    tester,
  ) async {
    final repository = FakeSponsorAdminRepository()
      ..brands = [pendingBrandFixture()]
      ..failBrandsWith = DioException.connectionError(
        requestOptions: RequestOptions(),
        reason: 'offline',
      );

    await _pump(tester, repository);

    expect(
      find.text('Could not load the brands waiting for review.'),
      findsOneWidget,
    );
    expect(find.text('SKYBET'), findsNothing);

    repository.failBrandsWith = null;

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('SKYBET'), findsOneWidget);
  });

  testWidgets('a failed quiz load does not take the brands section down', (
    tester,
  ) async {
    final repository = FakeSponsorAdminRepository()
      ..brands = [pendingBrandFixture()]
      ..failQuizzesWith = DioException.connectionError(
        requestOptions: RequestOptions(),
        reason: 'offline',
      );

    await _pump(tester, repository);

    expect(find.text('SKYBET'), findsOneWidget);
    expect(
      find.text('Could not load the quizzes waiting for review.'),
      findsOneWidget,
    );
  });
}

/// The row that holds both [label] and the [icon] — the correct-answer mark
/// has to sit beside its own option, not merely somewhere in the card.
Finder _rowOf(String label, IconData icon) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Row)).first,
  matching: find.byIcon(icon),
);

DioException _refusal(String message) => DioException(
  requestOptions: RequestOptions(),
  response: Response(
    requestOptions: RequestOptions(),
    statusCode: 409,
    data: {'message': message},
  ),
);

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorAdminRepository repository, {
  bool isAdmin = true,
}) async {
  tester.view.physicalSize = const Size(1000, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sponsorAdminRepositoryProvider.overrideWith((ref) => repository),
        currentUserProvider.overrideWith(
          (ref) async => User(id: 1, nickname: 'root', isAdmin: isAdmin),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: AdminSponsorsPage()),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}
