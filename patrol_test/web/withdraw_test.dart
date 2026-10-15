// e2e-needs: wallet withdraw
//
// A withdrawal end to end, in the real web client signed in as white, with a
// real chain under it. White has $300 and no KYC. The form says where the
// money is in three cells, judges the address while it is typed and drops the
// error once it is fixed (EG-584), and says, while the amount is typed,
// whether it stays within the $100 that may leave without an identity check
// (EG-588). A $60 request is filed and sits first in the payout queue; its own
// screen cancels it for free, and the header's balance is whole again
// (EG-585). A second $60 is approved by the admin and goes out on the chain:
// its screen follows it by itself to Completed, with the hash and the total
// time (EG-586), and the destination now holds the $59 left after the $1 fee.
// The money history then reads "Credited" and "Cancelled by you" (EG-589).
//
// Only the end state of the payout is asserted here, with the on-chain delta.
// The stand sends and confirms it in about 4 s, under the screen's 5 s poll,
// so Processing and Sent cannot be watched deterministically. Those stages are
// pinned by the widget tests in test/features/wallet/
// wallet_withdraw_status_test.dart: "an approved request is being signed and
// has no hash yet", "a broadcast request carries its hash and a way to check
// it" and "every step a request has reached shows its time".
//
// The seed is the back repo's scripts/e2e-wallet.sh with the role `withdraw`:
// white's $300 is written by SQL and black is made an admin, on a stand with
// its own Anvil and mock USDT (E2E_CHAIN=anvil). The approval is the test's,
// over HTTP, as the admin; the signing, the broadcast and the confirmation are
// the backend's own, against that chain. The stand checks no e-mailed code, so
// its code endpoint answers 404 and each summary must ask for none
// (expectNoCodeField, EG-593).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/balance_pill.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_buckets.dart';

import '../support/fairplay.dart' show openPath, pillFigure;
import '../support/real_app.dart';
import '../support/session.dart';
import '../support/viewport.dart';
import '../support/waits.dart';
import '../support/wallet.dart';

/// The amount in the withdrawal form's cell labelled [label], or null while
/// it is not on screen.
String? _cell(PatrolIntegrationTester $, String label) {
  final bucket = find.byWidgetPredicate(
    (w) => w is WalletBucket && w.label == label,
  );

  final amount = find.descendant(
    of: bucket,
    matching: find.textContaining(r'$'),
  );

  return amount.evaluate().isEmpty
      ? null
      : $.tester.widget<Text>(amount.first).data;
}

/// What the header's balance pill shows: the available figure alone.
String? _pill(PatrolIntegrationTester $) {
  final figure = find.descendant(
    of: find.byType(BalancePill),
    matching: find.byType(Text),
  );

  return figure.evaluate().isEmpty
      ? null
      : $.tester.widget<Text>(figure.first).data;
}

Future<void> _waitForPill(PatrolIntegrationTester $, double value) => waitUntil(
  $,
  () => pillFigure(value).hasMatch(_pill($) ?? ''),
  () =>
      'the balance pill to show ${value.toStringAsFixed(2)} (it shows '
      '${_pill($)})',
);

Future<void> _waitForText(PatrolIntegrationTester $, Pattern text) => waitUntil(
  $,
  () => find.textContaining(text).evaluate().isNotEmpty,
  () => 'a text containing "$text"',
);

/// The id of the newest withdrawal the server lists as [status], other than
/// [except].
Future<int> _newestWithdrawal(String status, {int? except}) async {
  final rows = await whiteWithdrawals();

  final match = rows
      .where((r) => r['status'] == status && r['id'] != except)
      .toList();

  expect(
    match,
    isNotEmpty,
    reason: 'a $status withdrawal in GET /wallet/withdrawals: $rows',
  );

  return match.first['id'] as int;
}

void main() {
  patrolTest(
    'a withdrawal is judged as it is typed, cancelled for free while queued, '
    'and a second one goes out on the chain and shows up in the history',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      requireCredentials();
      requireWallet();

      final t = AppLocale.en.buildSync().wallet;
      final available = double.parse(walletAvailable);
      final allowance = '\$$walletAllowance';
      final eth = t.network.eth;

      /// From the network to the summary's confirm, for [amount] dollars.
      Future<void> fileWithdrawal(String amount) async {
        await openPath($, '/wallet/withdraw');
        await $(WalletWithdrawDialog).waitUntilExists();
        await tapInView($, $(E2eKeys.withdrawNetwork('eth')));
        await enterTextInView($, $(E2eKeys.withdrawAddress), walletDestination);
        await enterTextInView($, $(E2eKeys.withdrawAmount), amount);
        await waitForWithdrawButton($, t.withdraw.continueToSummary);
        await tapInView($, $(E2eKeys.withdrawContinue));
        await $(t.withdraw.confirmWait).waitUntilExists();
        expectNoCodeField($);
        await tapInView($, $(E2eKeys.withdrawConfirm));
      }

      await runRealApp($, () async {
        await signInAsWhite($);
        await $(E2eKeys.navTournaments).waitUntilExists();
        await _waitForPill($, available);

        logStep('the form: \$$walletAvailable available, nothing held');
        await openPath($, '/wallet/withdraw');
        await $(WalletWithdrawDialog).waitUntilExists();
        await waitUntil(
          $,
          () =>
              _cell($, t.popover.available) == '\$$walletAvailable' &&
              _cell($, t.popover.inEscrow) == r'$0.00' &&
              _cell($, t.popover.pendingWithdrawal) == r'$0.00',
          () =>
              'the cells to read \$$walletAvailable / \$0.00 / \$0.00 (they '
              'read ${_cell($, t.popover.available)} / '
              '${_cell($, t.popover.inEscrow)} / '
              '${_cell($, t.popover.pendingWithdrawal)})',
        );

        logStep('an address that is not one, then the right one (EG-584)');
        await tapInView($, $(E2eKeys.withdrawNetwork('eth')));
        await enterTextInView($, $(E2eKeys.withdrawAddress), '0x12345');
        await $(t.withdraw.addressInvalid(network: eth)).waitUntilExists();
        await enterTextInView($, $(E2eKeys.withdrawAddress), walletDestination);
        await $(t.withdraw.addressValid(network: eth)).waitUntilExists();
        expect(
          $(t.withdraw.addressInvalid(network: eth)).exists,
          isFalse,
          reason: 'the error goes once the address is fixed',
        );

        logStep('\$250 is past the $allowance allowance');
        await enterTextInView($, $(E2eKeys.withdrawAmount), '250');
        await $(
          t.withdraw.allowancePast(allowance: allowance, left: allowance),
        ).waitUntilExists();
        await waitForWithdrawButton($, t.withdraw.verifyToContinue);

        logStep('\$60 is within it');
        await enterTextInView($, $(E2eKeys.withdrawAmount), '60');
        await $(
          t.withdraw.allowanceLeft(allowance: allowance, left: allowance),
        ).waitUntilExists();
        await waitForWithdrawButton($, t.withdraw.continueToSummary);

        logStep('the summary promises a free cancel; filing \$60');
        await tapInView($, $(E2eKeys.withdrawContinue));
        await $(t.withdraw.confirmTitle).waitUntilExists();
        await $(t.withdraw.confirmWait).waitUntilExists();
        expectNoCodeField($);
        await tapInView($, $(E2eKeys.withdrawConfirm));

        logStep('its own screen: queued, first in line, the money reserved');
        await $(WalletWithdrawStatusDialog).waitUntilExists();
        await $(t.withdrawStatus.queued).waitUntilExists();
        await _waitForText($, t.withdrawStatus.queuePosition(n: 1));
        await _waitForPill($, available - 60);

        final cancelledId = await _newestWithdrawal('REQUESTED');

        logStep('cancelling withdrawal #$cancelledId (EG-585)');
        await tapInView($, $(E2eKeys.withdrawCancel));
        await waitUntil(
          $,
          () => withdrawalChip($) == t.withdrawStatus.cancelled,
          () =>
              'the chip to read ${t.withdrawStatus.cancelled} (it reads '
              '${withdrawalChip($)})',
        );
        await $(t.withdrawStatus.cancelledStep).waitUntilExists();

        logStep('the header balance is whole again');
        await _waitForPill($, available);

        logStep('a second \$60, approved by the admin');
        await tapInView($, $(E2eKeys.withdrawStatusClose));
        await waitUntil(
          $,
          () => find.byType(WalletWithdrawStatusDialog).evaluate().isEmpty,
          () => 'the withdrawal screen to close',
        );
        await fileWithdrawal('60');
        await $(WalletWithdrawStatusDialog).waitUntilExists();
        await $(t.withdrawStatus.queued).waitUntilExists();
        await _waitForText($, t.withdrawStatus.queuePosition(n: 1));

        final sentId = await _newestWithdrawal(
          'REQUESTED',
          except: cancelledId,
        );

        final before = await usdtBalanceOf(walletDestination);

        await approveWithdrawal(sentId);

        logStep('the screen follows #$sentId to Completed by itself');

        // Only the end state is asserted. On the stand the payout is approved,
        // sent and confirmed in about 4 s, under the screen's 5 s poll, so
        // Processing and Sent may never be drawn; the widget tests pin those.
        // The chips seen on the way are kept for a failure message alone.
        final started = DateTime.now();
        final chips = <String>[];
        String? lastChip;

        await waitUntil(
          $,
          () {
            final chip = withdrawalChip($);

            if (chip != lastChip) {
              lastChip = chip;
              chips.add(
                '${DateTime.now().difference(started).inSeconds} s: '
                '${chip ?? 'no chip'}',
              );
            }

            return chip == t.withdrawalStatus.completed;
          },
          () =>
              'the screen to read ${t.withdrawalStatus.completed} (its chip '
              'read ${chips.join(' → ')})',
          timeout: const Duration(seconds: 90),
        );

        final sent = (await whiteWithdrawals()).firstWhere(
          (r) => r['id'] == sentId,
        );

        final hash = sent['txHash'] as String;
        final shortHash =
            '${hash.substring(0, 6)}…${hash.substring(hash.length - 4)}';

        final shortDestination =
            '${walletDestination.substring(0, 6)}…'
            '${walletDestination.substring(walletDestination.length - 4)}';

        logStep('credited: $shortHash, the total time');
        await $(shortHash).waitUntilExists();
        await _waitForText(
          $,
          t.withdrawStatus.creditedNote(
            amount: r'$59.00',
            address: shortDestination,
          ),
        );
        await _waitForText(
          $,
          RegExp(
            RegExp.escape(
              t.withdrawStatus.totalTime(duration: '@'),
            ).replaceFirst('@', '.+'),
          ),
        );

        final after = await usdtBalanceOf(walletDestination);

        expect(
          after - before,
          closeTo(59, 0.000001),
          reason:
              '$walletDestination held $before USDT before the approval and '
              '$after after it: the \$60 less the \$1 fee should have landed',
        );
        logStep('the destination holds $after USDT, $before before');
        await _waitForPill($, available - 60);

        logStep('the money history: Credited, and Cancelled by you');
        await tapInView($, $(E2eKeys.withdrawViewHistory));

        bool rowReads(int id, String label) => find
            .descendant(
              of: find.byKey(E2eKeys.walletHistoryWithdrawal(id)),
              matching: find.text(label),
            )
            .evaluate()
            .isNotEmpty;

        await waitUntil(
          $,
          () =>
              rowReads(sentId, t.withdrawStatus.credited) &&
              rowReads(cancelledId, t.withdrawalStatus.cancelled),
          () =>
              'the history rows of #$sentId and #$cancelledId to read '
              '"${t.withdrawStatus.credited}" and '
              '"${t.withdrawalStatus.cancelled}"',
        );
      });
    },
  );
}
