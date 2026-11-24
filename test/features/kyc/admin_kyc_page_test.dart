import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_review_providers.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';
import 'package:playchess2earn/src/features/kyc/domain/errors/kyc_review_exception.dart';
import 'package:playchess2earn/src/features/kyc/integration/pages.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/pump_at.dart';
import 'kyc_review_fakes.dart';

final _t = AppLocale.en.buildSync().kyc.admin;

Future<FakeKycReviewRepository> _pump(
  WidgetTester tester, {
  FakeKycReviewRepository? repo,
  bool isAdmin = true,
}) async {
  final fake = repo ?? FakeKycReviewRepository(pending: [pendingReview()]);

  await pumpAtWidth(
    tester,
    1440,
    const AdminKycPage(),
    scope: (shell) => ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => User(id: 1, nickname: 'root', isAdmin: isAdmin),
        ),
        kycReviewRepositoryProvider.overrideWithValue(fake),
      ],
      child: shell,
    ),
  );
  await tester.pumpAndSettle();

  return fake;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder get _confirm => find.byKey(E2eKeys.adminKycApproveConfirm);

/// Whether [button] takes a press. The kit draws a disabled one as a
/// [GestureDetector] with no handler; `onPressed` itself is private.
bool _isEnabled(WidgetTester tester, Finder button) {
  final gesture = tester.widget<GestureDetector>(
    find.descendant(of: button, matching: find.byType(GestureDetector)).first,
  );

  return gesture.onTap != null;
}

/// Opens submission [id]'s approve form and fills what is given.
Future<void> _fillApproval(
  WidgetTester tester, {
  int id = 11,
  String? country,
  String? type,
  String? number,
}) async {
  await _tap(tester, find.byKey(E2eKeys.adminKycApprove(id)));

  if (country != null) {
    await tester.enterText(find.byKey(E2eKeys.adminKycCountry), country);
    await tester.pump();
  }

  if (type != null) {
    await _tap(tester, find.byKey(E2eKeys.adminKycDocumentType(type)));
  }

  if (number != null) {
    await tester.enterText(find.byKey(E2eKeys.adminKycDocumentNumber), number);
    await tester.pump();
  }
}

void main() {
  group('the guard', () {
    testWidgets('a player who is not an administrator sees a not-found page', (
      tester,
    ) async {
      final repo = await _pump(tester, isAdmin: false);

      expect(find.byType(NotFoundPage), findsOneWidget);
      expect(repo.reads, isEmpty);
    });

    testWidgets('an administrator sees the pending queue', (tester) async {
      final repo = await _pump(tester);

      expect(find.text(_t.title), findsOneWidget);
      expect(repo.reads, [KycVerificationStatus.pending]);
      expect(find.byKey(E2eKeys.adminKycCard(11)), findsOneWidget);
      expect(find.text('Magnus'), findsOneWidget);
      expect(find.byKey(E2eKeys.adminKycApprove(11)), findsOneWidget);
      expect(find.byKey(E2eKeys.adminKycReject(11)), findsOneWidget);
    });
  });

  group('approving', () {
    testWidgets('stays off until the country, the type and the number are in', (
      tester,
    ) async {
      final repo = await _pump(tester);

      await _fillApproval(tester);

      expect(_isEnabled(tester, _confirm), isFalse);

      await tester.enterText(find.byKey(E2eKeys.adminKycCountry), 'de');
      await tester.pump();

      expect(_isEnabled(tester, _confirm), isFalse);

      await _tap(tester, find.byKey(E2eKeys.adminKycDocumentType('PASSPORT')));

      expect(_isEnabled(tester, _confirm), isFalse);

      await tester.enterText(find.byKey(E2eKeys.adminKycDocumentNumber), '   ');
      await tester.pump();

      expect(_isEnabled(tester, _confirm), isFalse, reason: 'a blank number');

      await tester.enterText(
        find.byKey(E2eKeys.adminKycDocumentNumber),
        'C01X00T47',
      );
      await tester.pump();

      expect(_isEnabled(tester, _confirm), isTrue);
      expect(repo.approvals, isEmpty);
    });

    testWidgets('a one-letter country keeps it off', (tester) async {
      await _pump(tester);
      await _fillApproval(
        tester,
        country: 'D',
        type: 'ID_CARD',
        number: 'C01X00T47',
      );

      expect(_isEnabled(tester, _confirm), isFalse);
    });

    testWidgets('sends the country upper-cased, the type and the number', (
      tester,
    ) async {
      final repo = await _pump(tester);

      await _fillApproval(
        tester,
        country: 'de',
        type: 'DRIVING_LICENCE',
        number: ' C01X00T47 ',
      );

      // The field shows the code it will send.
      expect(find.text('DE'), findsOneWidget);

      await _tap(tester, _confirm);

      expect(repo.approvals, [
        (
          11,
          const KycApproval(
            country: 'DE',
            documentType: .drivingLicence,
            documentNumber: 'C01X00T47',
          ),
        ),
      ]);
      // Approved, so it has left the pending queue and the page says so.
      expect(find.byKey(E2eKeys.adminKycCard(11)), findsNothing);
      expect(find.text(_t.approved(nickname: 'Magnus')), findsOneWidget);
    });

    testWidgets(
      'a document another account was verified with is held and named',
      (tester) async {
        final repo = await _pump(
          tester,
          repo: FakeKycReviewRepository(
            pending: [pendingReview()],
            duplicateOf: 3,
          ),
        );

        await _fillApproval(
          tester,
          country: 'DE',
          type: 'PASSPORT',
          number: 'C01X00T47',
        );
        await _tap(tester, _confirm);

        expect(repo.approvals, hasLength(1));
        expect(
          find.text(
            'Held: this document was already used to verify account #3',
          ),
          findsOneWidget,
        );
        expect(find.text(_t.approved(nickname: 'Magnus')), findsNothing);
        // Held, not pending: the row is out of the pending queue.
        expect(find.byKey(E2eKeys.adminKycCard(11)), findsNothing);
      },
    );

    testWidgets(
      'a refusal shows the server\'s message and keeps the form open',
      (tester) async {
        const message = 'Document fingerprinting is not configured';

        await _pump(
          tester,
          repo: FakeKycReviewRepository(
            pending: [pendingReview()],
            approveRefusal: const KycReviewException(
              statusCode: 503,
              message: message,
            ),
          ),
        );

        await _fillApproval(
          tester,
          country: 'DE',
          type: 'PASSPORT',
          number: 'C01X00T47',
        );
        await _tap(tester, _confirm);

        expect(find.byKey(E2eKeys.adminKycFormError), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(_confirm, findsOneWidget);
        expect(find.byKey(E2eKeys.adminKycNotice), findsNothing);
      },
    );

    testWidgets('a refusal with no message says something went wrong', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: FakeKycReviewRepository(
          pending: [pendingReview()],
          approveRefusal: const KycReviewException(statusCode: 400),
        ),
      );

      await _fillApproval(
        tester,
        country: 'DE',
        type: 'PASSPORT',
        number: 'C01X00T47',
      );
      await _tap(tester, _confirm);

      expect(find.text(_t.failed), findsOneWidget);
    });
  });

  group('the suspected duplicates', () {
    testWidgets('a tab of their own lists them with the account they match', (
      tester,
    ) async {
      final repo = await _pump(
        tester,
        repo: FakeKycReviewRepository(
          pending: [pendingReview()],
          duplicates: [duplicateReview()],
        ),
      );

      expect(find.byKey(E2eKeys.adminKycCard(12)), findsNothing);

      await _tap(
        tester,
        find.byKey(E2eKeys.adminKycTab('DUPLICATE_SUSPECTED')),
      );

      expect(repo.reads, contains(KycVerificationStatus.duplicateSuspected));
      expect(find.byKey(E2eKeys.adminKycCard(12)), findsOneWidget);
      expect(find.byKey(E2eKeys.adminKycCard(11)), findsNothing);
      expect(find.text('Matches account #3'), findsOneWidget);
      // Only Reject: a suspected duplicate cannot be approved.
      expect(find.byKey(E2eKeys.adminKycReject(12)), findsOneWidget);
      expect(find.byKey(E2eKeys.adminKycApprove(12)), findsNothing);
    });

    testWidgets('rejecting one sends the note and takes it off the list', (
      tester,
    ) async {
      final repo = await _pump(
        tester,
        repo: FakeKycReviewRepository(duplicates: [duplicateReview()]),
      );

      await _tap(
        tester,
        find.byKey(E2eKeys.adminKycTab('DUPLICATE_SUSPECTED')),
      );
      await _tap(tester, find.byKey(E2eKeys.adminKycReject(12)));

      final reject = find.byKey(E2eKeys.adminKycRejectConfirm);

      expect(_isEnabled(tester, reject), isFalse);

      await tester.enterText(
        find.byKey(E2eKeys.adminKycRejectNote),
        ' This document belongs to another account. ',
      );
      await tester.pump();
      await _tap(tester, reject);

      expect(repo.rejections, [
        (
          12,
          const KycRejection(note: 'This document belongs to another account.'),
        ),
      ]);
      expect(find.byKey(E2eKeys.adminKycCard(12)), findsNothing);
      expect(find.text(_t.rejected(nickname: 'Hikaru')), findsOneWidget);
    });
  });
}
