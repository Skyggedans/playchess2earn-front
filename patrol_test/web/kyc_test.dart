// e2e-needs: wallet kyc
//
// The identity check a larger withdrawal waits for, end to end, in the real
// web client signed in as white. White has $300 and a verification that
// failed: the ID photo was rejected with a reason, the selfie accepted. $250
// is past the $100 that may leave without the check, so the form files it to
// wait for one; the summary says so, and confirming lands on the verification
// page (EG-587). The page gives the reviewer's reason, names the $250 waiting
// for the retake, keeps the accepted selfie fixed, with no control, and offers
// only the ID a new photo (EG-590).
// The new photo goes up through the browser's own file chooser, and the page
// holds a draft with both photos — the selfie carried over from the rejected
// attempt (EG-583) — and the $250 waiting on it. Submitted, it is in review
// under both photos' own names, and the page promises the withdrawal goes on
// by itself. The admin approves; the page turns verified on its own, and
// "Continue withdrawal" opens the withdrawal, released from the wait and
// queued for payout.
//
// The seed is the back repo's scripts/e2e-wallet.sh with the role `kyc`: the
// rejected verification is filed over HTTP (two uploads, a submit, the admin's
// rejection of the ID alone), on a stand that keeps the photos in a local
// directory (E2E_CHAIN=anvil). The photo is Playwright's answer to
// file_picker's chooser ($.platform.web.uploadFile); the upload, the review
// and the release are the backend's own. The approval is the test's, over
// HTTP, as the admin. The stand checks no e-mailed code, so its code endpoint
// answers 404 and the summary must ask for none (expectNoCodeField, EG-593).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/kyc/integration/pages.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';

import '../support/fairplay.dart' show openPath;
import '../support/fixtures.dart';
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/viewport.dart';
import '../support/waits.dart';
import '../support/wallet.dart';

/// The name the seed uploaded the selfie under (scripts/e2e-wallet.sh), which
/// the accepted selfie keeps through the retake.
const _seededSelfieName = 'selfie.jpg';

/// Whether [text] is on the row of the photo of [kind] (`idDocument` or
/// `selfie`).
bool _rowShows(String kind, String text) => find
    .descendant(
      of: find.byKey(E2eKeys.kycDocumentRow(kind)),
      matching: find.text(text),
    )
    .evaluate()
    .isNotEmpty;

/// Whether the button under [key] is drawn at full strength, the way the ui
/// kit draws one that takes taps (a disabled one is faded).
bool _isEnabled(Key key) {
  final fade = find.descendant(
    of: find.byKey(key),
    matching: find.byType(Opacity),
  );

  return fade.evaluate().isNotEmpty &&
      (fade.evaluate().first.widget as Opacity).opacity == 1;
}

/// [template] with its one parameter, written as `@`, matching anything.
RegExp _pattern(String template) =>
    RegExp(RegExp.escape(template).replaceFirst('@', '.+'));

void main() {
  patrolTest(
    'a withdrawal past the allowance waits for the retaken identity check, '
    'and goes into the payout queue by itself once the admin approves it',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireWallet();

      final t = AppLocale.en.buildSync();
      final w = t.wallet;
      final k = t.kyc;
      final upload = $(E2eKeys.kycUpload('idDocument'));

      await runRealApp($, () async {
        await signInAsWhite($);
        await $(E2eKeys.navTournaments).waitUntilExists();

        logStep('\$250 is past the \$$walletAllowance allowance');
        await openPath($, '/wallet/withdraw');
        await $(WalletWithdrawDialog).waitUntilExists();
        await tapInView($, $(E2eKeys.withdrawNetwork('eth')));
        await enterTextInView($, $(E2eKeys.withdrawAddress), walletDestination);
        await enterTextInView($, $(E2eKeys.withdrawAmount), '250');
        await waitForWithdrawButton($, w.withdraw.verifyToContinue);

        logStep('the summary: it waits for the check');
        await tapInView($, $(E2eKeys.withdrawContinue));
        await $(w.withdraw.deferredNote(amount: r'$250.00')).waitUntilExists();
        expectNoCodeField($);
        await tapInView($, $(E2eKeys.withdrawConfirm));

        logStep('the verification page, where the last attempt failed');
        await $(KycVerificationPage).waitUntilExists();
        await $(k.rejectedTitle).waitUntilExists();
        await $(walletKycReason).waitUntilExists();
        await $(k.waitingBanner(amount: r'$250')).waitUntilExists();
        await waitUntil(
          $,
          () => _rowShows('selfie', k.statusAccepted),
          () => 'the selfie\'s row to read "${k.statusAccepted}"',
        );
        expect(
          $(E2eKeys.kycUpload('selfie')).exists,
          isFalse,
          reason: 'an accepted selfie is fixed: no control to replace it',
        );
        await $(k.statusRejected).waitUntilExists();
        expect(
          upload.$(k.uploadNew).exists,
          isTrue,
          reason: 'the rejected ID offers "${k.uploadNew}"',
        );

        logStep('a new photo of the ID, through the file chooser');
        await $.tester.ensureVisible(upload.first);
        await $.pump();

        // uploadFile waits for the next file chooser and answers it, so it is
        // started before the click that opens one. The click is Playwright's,
        // on the button's node in the page, not a tap Flutter fakes: Chromium
        // opens a file chooser only within a few seconds of real input, and a
        // Flutter tap is none.
        final chosen = $.platform.web.uploadFile(
          files: [
            UploadFileData(
              name: retakePhotoName,
              content: retakePhoto,
              mimeType: 'image/jpeg',
            ),
          ],
        );

        await $.pump(const Duration(milliseconds: 500));
        await $.platform.web.tap(
          WebSelector(role: 'button', text: k.uploadNew),
        );
        await chosen.timeout(
          const Duration(seconds: 30),
          onTimeout: () => fail(
            'no file chooser opened within 30 s of tapping "${k.uploadNew}"',
          ),
        );

        logStep('a draft: the selfie carried over, the new ID, \$250 waiting');
        await waitUntil(
          $,
          () => _isEnabled(E2eKeys.kycSubmit),
          () => '"${k.submit}" to be offered and enabled',
        );
        expect(
          _rowShows('selfie', k.statusAccepted),
          isTrue,
          reason: 'the accepted selfie is carried into the draft',
        );
        expect(
          upload.$(k.replace).exists,
          isTrue,
          reason: 'the ID tile now holds a photo',
        );
        await $(k.waitingBanner(amount: r'$250')).waitUntilExists();

        logStep('submitting for review');
        await tapInView($, $(E2eKeys.kycSubmit));
        await $(E2eKeys.kycStatusBadge).waitUntilExists();
        await waitUntil(
          $,
          () => find
              .descendant(
                of: find.byKey(E2eKeys.kycStatusBadge),
                matching: find.textContaining(
                  _pattern(k.reviewBadge(hours: '@')),
                ),
              )
              .evaluate()
              .isNotEmpty,
          () => 'the badge to read "${k.reviewBadge(hours: 'N')}"',
        );
        await waitUntil(
          $,
          () =>
              _rowShows('idDocument', retakePhotoName) &&
              _rowShows('selfie', _seededSelfieName),
          () => 'the rows to name $retakePhotoName and $_seededSelfieName',
        );
        await $(k.reviewQueued).waitUntilExists();

        logStep('the admin approves; the page polls its way to verified');
        await approveKyc(await pendingKycId());
        await $(
          k.approvedTitle,
        ).waitUntilExists(timeout: const Duration(seconds: 60));

        logStep('Continue withdrawal: the \$250 is out of the wait and queued');
        await tapInView($, $(E2eKeys.kycContinueWithdrawal));

        try {
          await $(
            WalletWithdrawStatusDialog,
          ).waitUntilExists(timeout: const Duration(seconds: 20));
          await waitUntil(
            $,
            () =>
                withdrawalChip($) == w.withdrawStatus.inProgress &&
                find
                    .textContaining(w.withdrawStatus.queuePosition(n: 1))
                    .evaluate()
                    .isNotEmpty,
            () =>
                'the withdrawal\'s chip to read '
                '"${w.withdrawStatus.inProgress}", first in the payout queue '
                '(the chip reads ${withdrawalChip($)})',
            timeout: const Duration(seconds: 20),
          );
        } on Object catch (e) {
          // Where the button went and what the server holds: the two halves
          // of "was the withdrawal released".
          final isFormOpen = find
              .byType(WalletWithdrawDialog)
              .evaluate()
              .isNotEmpty;

          final rows = (await whiteWithdrawals()).map(
            (r) =>
                '#${r['id']} ${r['status']}, '
                'kycReleasedAt ${r['kycReleasedAt']}',
          );

          fail(
            '$e\nthe withdrawal form is ${isFormOpen ? '' : 'not '}open; '
            'GET /wallet/withdrawals lists ${rows.join('; ')}',
          );
        }

        await $(w.withdrawStatus.queued).waitUntilExists();
        expect(
          $(w.withdrawStatus.kycStep).exists,
          isFalse,
          reason: 'a released withdrawal no longer waits for the check',
        );
      });
    },
  );
}
