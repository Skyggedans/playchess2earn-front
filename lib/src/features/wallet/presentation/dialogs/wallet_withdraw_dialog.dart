import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/cents_input_formatter.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/kyc/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/withdrawal_code_refusal.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/withdrawal_kyc_gate.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_navigation.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_buckets.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_network_row.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/withdrawal_code_field.dart';

final _trcAddress = RegExp(r'^T[1-9A-HJ-NP-Za-km-z]{25,40}$');
final _evmAddress = RegExp(r'^0x[0-9a-fA-F]{40}$');

/// Which half of the form is showing. Two steps in one widget rather than two
/// routes: going back has to return the amount and the address exactly as they
/// were typed, and a second route would have to carry them there and back.
enum _WithdrawStep { form, confirm }

/// What the typed address amounts to for the selected network: nothing yet,
/// well-formed, or wrong. Derived on every build, so a fixed address, or a
/// switched network, changes the verdict without waiting for Continue.
enum _AddressCheck { empty, valid, invalid }

/// The withdrawal form, drawn by `/wallet/withdraw`.
///
/// No `Scaffold`: it renders inside a [DialogRoute] and supplies its own modal
/// chrome, the same as the deposit flow.
///
/// [availableUsd] is only a seed for the first frame — the live balance is
/// watched below and wins as soon as it arrives. Callers that already have it
/// pass it to spare the form a flash of zero.
///
/// An account the identity check still stands in front of sees no form at all
/// but the check's own state (EG-843): decided from the limits quote before the
/// form draws, and from a 403 the code request or the filing meets after.
class WalletWithdrawDialog extends HookConsumerWidget {
  const WalletWithdrawDialog({super.key, this.availableUsd});

  final double? availableUsd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet;

    final networksAsync = ref.watch(walletNetworksProvider);
    final limitsAsync = ref.watch(walletWithdrawalLimitsProvider);
    // A refusal the server gave mid-flow outranks the quote it was opened on.
    final refused = useState<WithdrawalKycGate?>(null);
    final gate = refused.value ?? limitsAsync.asData?.value?.kycGate;
    // Until the limits answer, an account that may not withdraw must not see
    // the form flash up first. A limits read that failed is no verdict: the
    // form shows, and the server's own refusal still switches it.
    final isDeciding = limitsAsync.isLoading && !limitsAsync.hasValue;

    if (gate != null) {
      return _DialogFrame(child: _KycGateView(gate: gate));
    }

    // The whole balance, not just the spendable slice: the form has to say
    // where the rest of the money is, or "available" reads as "all you have"
    // and an escrowed stake looks like it went missing.
    final balance =
        ref.watch(walletBalanceProvider).asData?.value ??
        WalletBalance(
          availableUsd: availableUsd ?? 0,
          pendingUsd: 0,
          currency: 'USD',
        );

    const spinner = Padding(
      padding: EdgeInsets.symmetric(vertical: 32),
      child: Center(child: PfSpinner()),
    );

    return _DialogFrame(
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(t.withdraw.title, style: AppText.h2)),
              const _CloseButton(),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            t.withdraw.balanceNote,
            style: AppText.bodyDim.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 14),
          WalletBucketRow(balance: balance),
          const SizedBox(height: 18),
          // Only the chains the backend advertises can be withdrawn to; with
          // none of them enabled the form would submit a request the server
          // rejects, so it isn't offered at all.
          networksAsync.when(
            data: (networks) => networks.isEmpty
                ? PfMuted(t.withdraw.noNetworks)
                : isDeciding
                ? spinner
                : _WithdrawForm(
                    networks: networks,
                    balance: balance,
                    onKycGate: (shut) => refused.value = shut,
                  ),
            loading: () => spinner,
            error: (_, _) => PfMuted(t.withdraw.noNetworks),
          ),
        ],
      ),
    );
  }
}

/// The modal chrome both the form and the identity gate draw in.
class _DialogFrame extends StatelessWidget {
  const _DialogFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Palette.navy2,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        // The breakdown and its notices make this taller than a short viewport,
        // so the form scrolls rather than overflowing.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: child,
        ),
      ),
    );
  }
}

/// The dialog's close cross.
class _CloseButton extends StatelessWidget {
  const _CloseButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => closeWalletRoute(context),
      icon: const Icon(Icons.close, color: Palette.inkDim, size: 20),
    );
  }
}

/// What stands between this account and a withdrawal, in place of the form
/// (EG-843): a check to take, a review to wait for, or a refusal to ask
/// support about. Information, not an error — nothing here is red but the
/// refusal's own mark.
class _KycGateView extends ConsumerWidget {
  const _KycGateView({required this.gate});

  final WithdrawalKycGate gate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet.withdraw;

    // The review's usual length, where the check's own standing has it.
    final etaHours = gate == .inReview
        ? ref.watch(kycStandingProvider).asData?.value.reviewEtaHours
        : null;

    final (icon, color, title, body) = switch (gate) {
      .required => (
        Icons.verified_user_outlined,
        Palette.yellow,
        t.gateVerifyTitle,
        t.gateVerifyBody,
      ),
      .inReview => (
        Icons.hourglass_top_rounded,
        Palette.yellow,
        t.gateReviewTitle,
        etaHours != null && etaHours > 0
            ? t.gateReviewBodyEta(hours: etaHours)
            : t.gateReviewBody,
      ),
      .rejected => (
        Icons.error_outline_rounded,
        Palette.red,
        t.gateRejectedTitle,
        t.gateRejectedBody,
      ),
    };

    return Column(
      key: E2eKeys.withdrawKycGate(gate.name),
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        const Align(alignment: .centerRight, child: _CloseButton()),
        Icon(icon, size: 36, color: color),
        const SizedBox(height: 14),
        Text(title, textAlign: .center, style: AppText.h2),
        const SizedBox(height: 8),
        Text(
          body,
          textAlign: .center,
          style: AppText.bodyDim.copyWith(fontSize: 13),
        ),
        const SizedBox(height: 22),
        switch (gate) {
          .required => GoldButton(
            key: E2eKeys.withdrawKycVerify,
            expand: true,
            onPressed: () => const VerificationRoute().go(context),
            child: Text(t.gateVerify),
          ),
          .inReview => GhostButton(
            expand: true,
            onPressed: () => closeWalletRoute(context),
            child: Text(t.gateClose),
          ),
          .rejected => GoldButton(
            key: E2eKeys.withdrawKycSupport,
            expand: true,
            onPressed: () => unawaited(
              ref
                  .read(supportContactProvider)
                  .contact(subject: t.gateSupportSubject),
            ),
            child: Text(t.gateSupport),
          ),
        },
        // A refused photo can be taken again on the check's own page — support
        // is the way to ask why, not the only way forward.
        if (gate == .rejected) ...[
          const SizedBox(height: 10),
          GhostButton(
            key: E2eKeys.withdrawKycRetake,
            expand: true,
            onPressed: () => const VerificationRoute().go(context),
            child: Text(t.gateRetake),
          ),
        ],
      ],
    );
  }
}

/// The form proper. [balance] arrives live from the dialog above, so a
/// deposit landing while this is open moves the ceiling with it.
class _WithdrawForm extends HookConsumerWidget {
  const _WithdrawForm({
    required this.networks,
    required this.balance,
    required this.onKycGate,
  });

  final List<WalletNetworkInfo> networks;
  final WalletBalance balance;

  /// The server, or the allowance, put the identity check in front of this
  /// withdrawal: the dialog swaps the form for the check's state.
  final ValueChanged<WithdrawalKycGate> onKycGate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet;

    String networkLabel(WalletNetwork n) => switch (n) {
      .eth => t.network.eth,
      .trx => t.network.trx,
    };

    final network = useState(networks.preferredNetwork);
    final token = useState(WalletToken.usdt);
    final addressController = useTextEditingController();
    final amountController = useTextEditingController();
    final isSubmitting = useState(false);
    final isChecking = useState(false);
    final error = useState<String?>(null);
    final step = useState(_WithdrawStep.form);
    final confirmed = useState<WalletWithdrawalQuote?>(null);
    // Null while the server has not asked for a code. Its absence is how the
    // client learns the feature is switched off: nothing else announces it.
    final challenge = useState<WalletWithdrawalCode?>(null);
    final code = useState('');

    useListenable(amountController);
    useListenable(addressController);

    // A refusal belongs to the amount and address it was given for. Once either
    // changes it describes something that is no longer on screen.
    useEffect(() {
      var last = (addressController.text, amountController.text);

      void clearStale() {
        final now = (addressController.text, amountController.text);

        if (now == last) return;

        last = now;
        error.value = null;
      }

      addressController.addListener(clearStale);
      amountController.addListener(clearStale);

      return () {
        addressController.removeListener(clearStale);
        amountController.removeListener(clearStale);
      };
    }, [addressController, amountController]);

    // The quote is fetched once per chain, with no amount: it carries the
    // limits, not the arithmetic. The fee comes out of the amount on a fixed
    // rule, so netting it is done here rather than round-tripping every
    // keystroke — the server re-checks all of it on submit anyway.
    final quoteAsync = ref.watch(walletWithdrawalQuoteProvider(network.value));
    final quote = quoteAsync.asData?.value;

    final availableUsd = balance.availableUsd;
    final info = networks.firstWhere((n) => n.network == network.value);
    final fee = quote?.feeUsd ?? info.withdrawalFeeUsd;
    final minimum = quote?.minAmountUsd ?? info.minWithdrawalUsd;
    final dailyRemaining = quote?.dailyRemainingUsd ?? double.infinity;
    final maximum = quote?.maxAmountUsd ?? availableUsd;

    final amount = double.tryParse(amountController.text.trim()) ?? 0;
    final receive = (amount - fee).clamp(0, double.infinity).toDouble();

    final isBelowMinimum = amount > 0 && amount < minimum;
    final isOverBalance = amount > availableUsd;
    final isOverDailyLimit = !isOverBalance && amount > dailyRemaining;

    final address = addressController.text.trim();
    final addressCheck = address.isEmpty
        ? _AddressCheck.empty
        : (network.value == .trx ? _trcAddress : _evmAddress).hasMatch(address)
        ? _AddressCheck.valid
        : _AddressCheck.invalid;

    // Live from the quote's allowance, not only after the server refuses: the
    // user should see the wall coming while typing, not after Continue. Only a
    // positive allowance is one to state; a zero one never opens the form.
    final allowance = quote?.unverifiedAllowanceUsd ?? 0;
    final allowanceLeft = allowance > 0 ? quote?.unverifiedRemainingUsd : null;
    final isPastAllowance =
        allowanceLeft != null &&
        amount > allowanceLeft &&
        !isOverBalance &&
        !isOverDailyLimit;

    final canProceed =
        addressCheck == .valid &&
        amount > 0 &&
        !isBelowMinimum &&
        !isOverBalance &&
        !isOverDailyLimit &&
        (quote?.areWithdrawalsEnabled ?? true) &&
        !isChecking.value;

    Future<void> paste() async {
      try {
        final data = await Clipboard.getData(Clipboard.kTextPlain);
        final text = data?.text?.trim();

        if (text == null || text.isEmpty) return;

        addressController.value = TextEditingValue(
          text: text,
          selection: .collapsed(offset: text.length),
        );
      } on Exception {
        // A clipboard the browser or OS refuses to read (on the web the refusal
        // is not always a PlatformException): the field stays as it was and the
        // user types the address, as before.
      }
    }

    // A code asked for and refused. Only being asked too often is a refusal a
    // code request can meet; anything else is said as a failure.
    String codeRequestRefusal(WithdrawalCodeException refusal) =>
        switch (refusal.reason) {
          .throttled => t.withdraw.codeThrottled,
          _ => t.withdraw.failed(error: _message(refusal)),
        };

    // The server's verdict on this exact amount, fetched on the way to the
    // summary. It is what the summary quotes, so the numbers on the last
    // screen before the money moves are the server's, not this form's.
    Future<void> proceed() async {
      if (amount <= 0) {
        error.value = t.withdraw.amountRequired;

        return;
      }

      error.value = null;
      // Until the code request has answered too: a second tap in between
      // would ask for another code and void the one on its way.
      isChecking.value = true;

      try {
        final checked = await ref
            .read(walletActionsProvider.notifier)
            .checkWithdrawal(network: network.value, amount: amount);

        if (!checked.isValid) {
          // The identity check is no error with this amount: it has its own
          // screen, with its own way forward.
          final gate = checked.kycGate;

          if (gate != null) {
            onKycGate(gate);

            return;
          }

          error.value = checked.rejectionReason ?? t.withdraw.unavailable;

          return;
        }

        // A code, if this deployment asks for one. A server that does not
        // answers 404 or 503, and the summary simply carries no code field —
        // which is the same screen this had before the feature existed. Any
        // other failure keeps the form, with the reason, below.
        WalletWithdrawalCode? issued;

        try {
          issued = await ref
              .read(walletActionsProvider.notifier)
              .requestWithdrawalCode(
                network: network.value,
                token: token.value,
                toAddress: address,
                amount: amount,
              );
        } on WithdrawalCodeNotOfferedException {
          issued = null;
        }

        challenge.value = issued;
        code.value = '';
        confirmed.value = checked;
        step.value = .confirm;
      } on WithdrawalKycException catch (refusal) {
        onKycGate(refusal.gate);
      } on WithdrawalCodeException catch (refusal) {
        error.value = codeRequestRefusal(refusal);
      } catch (e) {
        error.value = t.withdraw.failed(error: _message(e));
      } finally {
        isChecking.value = false;
      }
    }

    Future<void> submit() async {
      error.value = null;
      isSubmitting.value = true;

      try {
        final filed = await ref
            .read(walletActionsProvider.notifier)
            .withdraw(
              network: network.value,
              token: token.value,
              toAddress: address,
              amount: amount,
              confirmationCode: challenge.value == null ? null : code.value,
            );

        if (!context.mounted) return;

        // Straight to the request's own screen rather than a snackbar over the
        // page: a payout takes minutes, and the one thing the user wants next
        // is to watch it move.
        WalletWithdrawStatusRoute(filed.id).pushReplacement(context);
      } on WithdrawalKycException catch (refusal) {
        isSubmitting.value = false;
        onKycGate(refusal.gate);
      } on WithdrawalCodeException catch (refusal) {
        isSubmitting.value = false;
        // Each of these has its own way out, so each says its own thing rather
        // than sharing one "that didn't work".
        error.value = switch (refusal.reason) {
          .required || .invalid => t.withdraw.codeInvalid,
          .expired => t.withdraw.codeExpired,
          .throttled => t.withdraw.codeThrottled,
        };
      } catch (e) {
        isSubmitting.value = false;
        error.value = t.withdraw.failed(error: _message(e));
      }
    }

    final quoted = confirmed.value;

    if (step.value == .confirm && quoted != null) {
      return _ConfirmStep(
        network: networkLabel(network.value),
        token: token.value == .usdt ? t.token.usdt : t.token.usdc,
        address: address,
        amount: amount,
        fee: quoted.feeUsd,
        receive: quoted.netAmountUsd ?? receive,
        error: error.value,
        isSubmitting: isSubmitting.value,
        challenge: challenge.value,
        code: code.value,
        onCode: (entered) => code.value = entered,
        onResend: () async {
          error.value = null;

          try {
            challenge.value = await ref
                .read(walletActionsProvider.notifier)
                .requestWithdrawalCode(
                  network: network.value,
                  token: token.value,
                  toAddress: address,
                  amount: amount,
                );

            code.value = '';
          } on WithdrawalKycException catch (refusal) {
            onKycGate(refusal.gate);
          } on WithdrawalCodeException catch (refusal) {
            error.value = codeRequestRefusal(refusal);
          } catch (e) {
            error.value = t.withdraw.failed(error: _message(e));
          }
        },
        onBack: () {
          error.value = null;
          step.value = .form;
        },
        onConfirm: submit,
      );
    }

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        _FieldLabel(t.withdraw.network),
        const SizedBox(height: 6),
        ...networks.map(
          (info) => WalletNetworkRow(
            key: E2eKeys.withdrawNetwork(info.network.name),
            network: info.network,
            // The time is left out when the server does not know it.
            detail: info.withdrawalEtaMinutes > 0
                ? t.withdraw.networkFeeEta(
                    fee: walletAmount(info.withdrawalFeeUsd),
                    minutes: info.withdrawalEtaMinutes,
                  )
                : t.withdraw.networkFee(
                    fee: walletAmount(info.withdrawalFeeUsd),
                  ),
            isSelected: info.network == network.value,
            onTap: () => network.value = info.network,
          ),
        ),
        const SizedBox(height: 14),
        _ChoiceRow<WalletToken>(
          label: t.withdraw.token,
          values: WalletToken.values,
          selected: token.value,
          labelOf: (tk) => tk == .usdt ? t.token.usdt : t.token.usdc,
          onSelect: (tk) => token.value = tk,
        ),
        const SizedBox(height: 14),
        _FieldLabel(t.withdraw.address),
        const SizedBox(height: 6),
        TextField(
          key: E2eKeys.withdrawAddress,
          controller: addressController,
          style: AppText.body.copyWith(fontSize: 13),
          decoration: InputDecoration(
            hintText: t.withdraw.addressHint(
              network: networkLabel(network.value),
            ),
            suffixIcon: _SuffixTextButton(
              key: E2eKeys.withdrawPaste,
              label: t.withdraw.paste,
              onPressed: paste,
            ),
          ),
        ),
        const SizedBox(height: 6),
        _AddressLine(check: addressCheck, network: networkLabel(network.value)),
        const SizedBox(height: 14),
        _FieldLabel(t.withdraw.amount),
        const SizedBox(height: 6),
        TextField(
          key: E2eKeys.withdrawAmount,
          controller: amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [CentsInputFormatter()],
          style: AppText.body,
          decoration: InputDecoration(
            prefixText: r'$ ',
            suffixIcon: _SuffixTextButton(
              label: t.withdraw.max,
              onPressed: maximum <= 0
                  ? null
                  : () => amountController.text = maximum.toStringAsFixed(2),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          t.withdraw.minimum(amount: walletAmount(minimum)),
          style: AppText.caption.copyWith(
            color: isBelowMinimum ? Palette.red : Palette.inkFaint,
          ),
        ),
        const SizedBox(height: 14),
        _AmountBreakdown(
          amount: amount,
          fee: fee,
          receive: receive,
          feeLabel: t.withdraw.feeNetwork(network: networkLabel(network.value)),
        ),
        if (isOverBalance) ...[
          const SizedBox(height: 10),
          _FormNotice(
            t.withdraw.overBalance,
            detail: balance.escrowUsd > 0
                ? t.withdraw.overBalanceEscrow(
                    escrow: walletAmount(balance.escrowUsd),
                  )
                : null,
          ),
        ],
        if (isOverDailyLimit) ...[
          const SizedBox(height: 10),
          _FormNotice(
            t.withdraw.overDailyLimit(
              limit: walletAmount(quote?.dailyLimitUsd ?? 0),
              left: walletAmount(dailyRemaining),
            ),
            detail: quote?.dailyResetsAt == null
                ? null
                : t.withdraw.dailyResets(
                    time: _utcClock(quote!.dailyResetsAt!),
                  ),
          ),
        ],
        if (quote?.verificationStatus == .inReview &&
            allowanceLeft != null) ...[
          const SizedBox(height: 10),
          Text(
            t.withdraw.verifyInReview(left: walletAmount(allowanceLeft)),
            style: AppText.captionFaint,
          ),
        ],
        if (allowanceLeft != null &&
            !isOverBalance &&
            !isOverDailyLimit &&
            (isPastAllowance || quote?.verificationStatus != .inReview)) ...[
          const SizedBox(height: 10),
          _InfoNotice(
            isPastAllowance
                ? t.withdraw.allowancePast(
                    allowance: walletAmount(allowance),
                    left: walletAmount(allowanceLeft),
                  )
                : t.withdraw.allowanceLeft(
                    allowance: walletAmount(allowance),
                    left: walletAmount(allowanceLeft),
                  ),
          ),
        ],
        if (quote?.areWithdrawalsEnabled == false) ...[
          const SizedBox(height: 10),
          _FormNotice(t.withdraw.unavailable),
        ],
        if (error.value != null) ...[
          const SizedBox(height: 12),
          Text(
            error.value!,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: GhostButton(
                expand: true,
                onPressed: () => closeWalletRoute(context),
                child: Text(t.withdraw.cancel),
              ),
            ),
            Expanded(
              child: GoldButton(
                key: E2eKeys.withdrawContinue,
                expand: true,
                // Past the allowance nothing can be filed before the check, so
                // the button goes straight to it rather than asking the server
                // to say so.
                onPressed: !canProceed
                    ? null
                    : isPastAllowance
                    ? () => onKycGate(
                        withdrawalKycGateOfStatus(quote?.verificationStatus),
                      )
                    : proceed,
                child: isChecking.value
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Palette.onPrimary,
                        ),
                      )
                    : Text(
                        isPastAllowance
                            ? t.withdraw.verifyToContinue
                            : t.withdraw.continueToSummary,
                      ),
              ),
            ),
          ],
        ),
        // The second way out wherever the allowance is crossed: hitting the cap
        // must not freeze what is under it, and somebody who wants their $80
        // today should not have to photograph a passport to get it.
        if (allowanceLeft != null && isPastAllowance && allowanceLeft > 0) ...[
          const SizedBox(height: 10),
          GhostButton(
            key: E2eKeys.withdrawWithoutVerification,
            expand: true,
            onPressed: () =>
                amountController.text = allowanceLeft.toStringAsFixed(2),
            child: Text(
              t.withdraw.verifyWithoutIt(amount: walletAmount(allowanceLeft)),
            ),
          ),
        ],
      ],
    );
  }

  /// "HH:mm" in UTC — the daily limit rolls over on the server's clock, not the
  /// user's.
  String _utcClock(DateTime moment) {
    final utc = moment.toUtc();

    return '${utc.hour.toString().padLeft(2, '0')}:'
        '${utc.minute.toString().padLeft(2, '0')}';
  }

  String _message(Object error) {
    final text = error.toString();

    return text.length > 120 ? '${text.substring(0, 120)}…' : text;
  }
}

/// The last screen before the money moves: exactly what will be sent, and
/// nothing that can still be edited.
///
/// The numbers are the server's — a quote asked for this exact amount — rather
/// than the form's arithmetic, so what is confirmed is what was checked. The
/// balance is still not among them: the quote deliberately does not check
/// funds, so a submit can still be refused for money, and this screen shows
/// that refusal rather than pretending to have ruled it out.
class _ConfirmStep extends StatelessWidget {
  const _ConfirmStep({
    required this.network,
    required this.token,
    required this.address,
    required this.amount,
    required this.fee,
    required this.receive,
    required this.error,
    required this.isSubmitting,
    required this.challenge,
    required this.code,
    required this.onCode,
    required this.onResend,
    required this.onBack,
    required this.onConfirm,
  });

  final String network;
  final String token;
  final String address;
  final double amount;
  final double fee;
  final double receive;
  final String? error;
  final bool isSubmitting;

  /// Null when this deployment does not ask for a code — the confirm step is
  /// then a summary and nothing more.
  final WalletWithdrawalCode? challenge;
  final String code;
  final ValueChanged<String> onCode;
  final VoidCallback onResend;
  final VoidCallback onBack;
  final VoidCallback onConfirm;

  /// Whether the button may fire: a code that was asked for has to be finished.
  bool get isComplete =>
      challenge == null || code.length == challenge!.codeLength;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.withdraw;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Text(t.confirmTitle, style: AppText.h2),
        const SizedBox(height: 4),
        Text(t.confirmNote, style: AppText.bodyDim.copyWith(fontSize: 13)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Palette.navy1,
            borderRadius: AppRadii.brMd,
            border: Border.all(color: Palette.line),
          ),
          child: Column(
            mainAxisSize: .min,
            children: [
              _SummaryRow(label: t.amountRow, value: walletAmount(amount)),
              _SummaryRow(label: t.fee, value: '− ${walletAmount(fee)}'),
              _SummaryRow(label: t.network, value: network),
              _SummaryRow(label: t.token, value: token),
              _SummaryRow(
                label: t.destination,
                value: walletShortHash(address),
                isMonospace: true,
              ),
              _SummaryRow(
                label: t.receive,
                value: walletAmount(receive),
                isTotal: true,
              ),
            ],
          ),
        ),
        if (challenge != null) ...[
          const SizedBox(height: 18),
          Text(
            t.codePrompt(email: challenge!.sentTo),
            textAlign: .center,
            style: AppText.bodyDim.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 12),
          WithdrawalCodeField(
            length: challenge!.codeLength,
            isEnabled: !isSubmitting,
            onCompleted: onCode,
          ),
          const SizedBox(height: 10),
          _ResendRow(challenge: challenge!, onResend: onResend),
        ],
        if (error != null) ...[
          const SizedBox(height: 12),
          Text(
            error!,
            textAlign: .center,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ],
        const SizedBox(height: 16),
        Text(t.confirmWait, textAlign: .center, style: AppText.captionFaint),
        const SizedBox(height: 14),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: GhostButton(
                expand: true,
                onPressed: isSubmitting ? null : onBack,
                child: Text(t.back),
              ),
            ),
            Expanded(
              child: GoldButton(
                key: E2eKeys.withdrawConfirm,
                expand: true,
                onPressed: isSubmitting || !isComplete ? null : onConfirm,
                child: isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Palette.onPrimary,
                        ),
                      )
                    : Text(t.submitAmount(amount: walletAmount(receive))),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Send another code", once the cooldown the server named has run out.
///
/// The clock is the server's [WalletWithdrawalCode.resendAvailableAt], not a
/// timer started here: the throttle is enforced there, and a client counting its
/// own seconds would offer a button that 429s.
class _ResendRow extends HookWidget {
  const _ResendRow({required this.challenge, required this.onResend});

  final WalletWithdrawalCode challenge;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.withdraw;
    final now = useState(DateTime.now());

    useInterval(() => now.value = DateTime.now(), const Duration(seconds: 1));

    final waiting = challenge.resendAvailableAt.difference(now.value);

    if (waiting.isNegative) {
      return Center(
        child: TextButton(
          onPressed: onResend,
          child: Text(
            t.codeResend,
            style: AppText.captionStrong.copyWith(color: Palette.yellow),
          ),
        ),
      );
    }

    return Text(
      t.codeResendIn(seconds: waiting.inSeconds + 1),
      textAlign: .center,
      style: AppText.captionFaint,
    );
  }
}

/// One line of the summary. The last one carries the number the user is really
/// agreeing to, so it is the only one drawn in the display face.
class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isMonospace = false,
    this.isTotal = false,
  });

  final String label;
  final String value;
  final bool isMonospace;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    final valueStyle = isTotal
        ? AppText.display.copyWith(fontSize: 19, color: Palette.yellow)
        : AppText.bodyStrong.copyWith(
            fontSize: 13,
            // The same face the deposit address is drawn in: a payout
            // destination is checked character by character.
            fontFamily: isMonospace ? 'monospace' : null,
          );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: isTotal
            ? null
            : const Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        crossAxisAlignment: .baseline,
        textBaseline: .alphabetic,
        spacing: 14,
        children: [
          Expanded(
            child: Text(label, style: AppText.bodyDim.copyWith(fontSize: 13)),
          ),
          Flexible(
            child: Text(value, textAlign: .end, style: valueStyle),
          ),
        ],
      ),
    );
  }
}

/// Amount, fee and what actually lands in the wallet. The fee is shown as its
/// own subtracted line rather than folded in, so the number under "You'll
/// receive" can be checked against the one that was typed.
class _AmountBreakdown extends StatelessWidget {
  const _AmountBreakdown({
    required this.amount,
    required this.fee,
    required this.receive,
    required this.feeLabel,
  });

  final double amount;
  final double fee;
  final double receive;
  final String feeLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _BreakdownRow(label: t.withdraw.amountRow, value: walletAmount(amount)),
        const SizedBox(height: 6),
        _BreakdownRow(label: feeLabel, value: '− ${walletAmount(fee)}'),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Palette.yellowFill12,
            borderRadius: AppRadii.brMd,
            border: Border.all(color: Palette.lineStrong),
          ),
          child: Row(
            mainAxisAlignment: .spaceBetween,
            crossAxisAlignment: .end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Text(t.withdraw.receive, style: AppText.captionStrong),
                    Text(
                      t.withdraw.receiveNote,
                      style: AppText.caption.copyWith(color: Palette.inkFaint),
                      overflow: .ellipsis,
                    ),
                  ],
                ),
              ),
              Text(
                walletAmount(receive),
                style: AppText.h2.copyWith(color: Palette.yellow),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: .spaceBetween,
      spacing: 12,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppText.bodyDim.copyWith(fontSize: 13),
            overflow: .ellipsis,
          ),
        ),
        Text(value, style: AppText.bodyStrong.copyWith(fontSize: 13)),
      ],
    );
  }
}

/// The one line under the address field: what to do, or whether what was typed
/// fits the selected network. Format only — it cannot know the wallet exists.
class _AddressLine extends StatelessWidget {
  const _AddressLine({required this.check, required this.network});

  final _AddressCheck check;
  final String network;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.withdraw;

    final (icon, color, text) = switch (check) {
      .empty => (null, Palette.inkFaint, t.addressNeutral),
      .valid => (
        Icons.check_circle_outline,
        Palette.green,
        t.addressValid(network: network),
      ),
      .invalid => (
        Icons.error_outline,
        Palette.red,
        t.addressInvalid(network: network),
      ),
    };

    return Row(
      crossAxisAlignment: .start,
      spacing: 6,
      children: [
        if (icon != null) Icon(icon, size: 14, color: color),
        Expanded(
          child: Text(text, style: AppText.caption.copyWith(color: color)),
        ),
      ],
    );
  }
}

class _FormNotice extends StatelessWidget {
  const _FormNotice(this.text, {this.detail});

  final String text;

  /// A second sentence under [text], for what the user can do about it.
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final style = AppText.caption.copyWith(color: Palette.red);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.red),
      ),
      child: Column(
        crossAxisAlignment: .start,
        spacing: 4,
        children: [
          Text(text, style: style),
          if (detail != null) Text(detail!, style: style),
        ],
      ),
    );
  }
}

/// A notice that is information rather than a refusal: a shield and quiet text,
/// not the red of [_FormNotice].
class _InfoNotice extends StatelessWidget {
  const _InfoNotice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        crossAxisAlignment: .start,
        spacing: 8,
        children: [
          const Icon(Icons.shield_outlined, size: 16, color: Palette.yellow),
          Expanded(
            child: Text(
              text,
              style: AppText.caption.copyWith(color: Palette.inkDim),
            ),
          ),
        ],
      ),
    );
  }
}

/// A text action inside a field's suffix — "Max", "Paste".
class _SuffixTextButton extends StatelessWidget {
  const _SuffixTextButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      // Without shrinkWrap the 48px tap target inflates the field past the
      // shared input height.
      style: TextButton.styleFrom(
        tapTargetSize: .shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: Size.zero,
      ),
      child: Text(
        label,
        style: AppText.captionStrong.copyWith(color: Palette.yellow),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppText.fieldLabel);
  }
}

class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({
    required this.label,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelect,
  });

  final String label;
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _FieldLabel(label),
        const SizedBox(height: 6),
        Row(
          spacing: 8,
          children: [
            for (final value in values)
              Expanded(
                child: _ChoiceChip(
                  label: labelOf(value),
                  isSelected: value == selected,
                  onTap: () => onSelect(value),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: .center,
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellowFill12 : Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: isSelected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Text(
          label,
          style: AppText.captionStrong.copyWith(
            color: isSelected ? Palette.yellow : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}
