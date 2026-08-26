import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';

final _trcAddress = RegExp(r'^T[1-9A-HJ-NP-Za-km-z]{25,40}$');
final _evmAddress = RegExp(r'^0x[0-9a-fA-F]{40}$');

/// The withdrawal form, drawn by `/wallet/withdraw`.
///
/// No `Scaffold`: it renders inside a [DialogRoute] and supplies its own modal
/// chrome, the same as the deposit flow.
///
/// [availableUsd] is only a seed for the first frame — the live balance is
/// watched below and wins as soon as it arrives. Callers that already have it
/// pass it to spare the form a flash of zero.
class WalletWithdrawDialog extends ConsumerWidget {
  const WalletWithdrawDialog({super.key, this.availableUsd});

  final double? availableUsd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet;

    final networksAsync = ref.watch(walletNetworksProvider);

    final available =
        ref.watch(walletBalanceProvider).asData?.value.availableUsd ??
        availableUsd ??
        0;

    return Dialog(
      backgroundColor: Palette.navy2,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        // The breakdown and its notices make this taller than a short viewport,
        // so the form scrolls rather than overflowing.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(t.withdraw.title, style: AppText.h2)),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close,
                      color: Palette.inkDim,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                t.withdraw.available(amount: walletAmount(available)),
                style: AppText.bodyDim.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 18),
              // Only the chains the backend advertises can be withdrawn to; with
              // none of them enabled the form would submit a request the server
              // rejects, so it isn't offered at all.
              networksAsync.when(
                data: (networks) => networks.isEmpty
                    ? PfMuted(t.withdraw.noNetworks)
                    : _WithdrawForm(
                        networks: networks,
                        availableUsd: available,
                      ),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: PfSpinner()),
                ),
                error: (_, _) => PfMuted(t.withdraw.noNetworks),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The form proper. [availableUsd] arrives live from the dialog above, so a
/// deposit landing while this is open moves the ceiling with it.
class _WithdrawForm extends HookConsumerWidget {
  const _WithdrawForm({required this.networks, required this.availableUsd});

  final List<WalletNetworkInfo> networks;
  final double availableUsd;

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
    final error = useState<String?>(null);

    useListenable(amountController);

    // The quote is fetched once per chain, with no amount: it carries the
    // limits, not the arithmetic. The fee comes out of the amount on a fixed
    // rule, so netting it is done here rather than round-tripping every
    // keystroke — the server re-checks all of it on submit anyway.
    final quoteAsync = ref.watch(walletWithdrawalQuoteProvider(network.value));
    final quote = quoteAsync.asData?.value;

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

    final canSubmit =
        amount > 0 &&
        !isBelowMinimum &&
        !isOverBalance &&
        !isOverDailyLimit &&
        (quote?.areWithdrawalsEnabled ?? true) &&
        !isSubmitting.value;

    Future<void> submit() async {
      final address = addressController.text.trim();
      final pattern = network.value == .trx ? _trcAddress : _evmAddress;

      if (!pattern.hasMatch(address)) {
        error.value = t.withdraw.invalidAddress(
          network: networkLabel(network.value),
        );

        return;
      }

      if (amount <= 0) {
        error.value = t.withdraw.amountRequired;

        return;
      }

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
            );

        if (!context.mounted) return;

        // Straight to the request's own screen rather than a snackbar over the
        // page: a payout takes minutes, and the one thing the user wants next
        // is to watch it move.
        WalletWithdrawStatusRoute(filed.id).pushReplacement(context);
      } catch (e) {
        isSubmitting.value = false;
        error.value = t.withdraw.failed(error: _message(e));
      }
    }

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        _ChoiceRow<WalletNetwork>(
          label: t.withdraw.network,
          values: networks.map((info) => info.network).toList(),
          selected: network.value,
          labelOf: networkLabel,
          onSelect: (n) => network.value = n,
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
          controller: addressController,
          style: AppText.body.copyWith(fontSize: 13),
          decoration: InputDecoration(
            hintText: t.withdraw.addressHint(
              network: networkLabel(network.value),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _FieldLabel(t.withdraw.amount),
        const SizedBox(height: 6),
        TextField(
          controller: amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: AppText.body,
          decoration: InputDecoration(
            prefixText: r'$ ',
            suffixIcon: _MaxButton(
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
          _FormNotice(t.withdraw.overBalance),
        ],
        if (isOverDailyLimit) ...[
          const SizedBox(height: 10),
          _FormNotice(
            t.withdraw.overDailyLimit(
              limit: walletAmount(quote?.dailyLimitUsd ?? 0),
              left: walletAmount(dailyRemaining),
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
                onPressed: () => Navigator.of(context).pop(),
                child: Text(t.withdraw.cancel),
              ),
            ),
            Expanded(
              child: GoldButton(
                expand: true,
                onPressed: canSubmit ? submit : null,
                child: isSubmitting.value
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Palette.onPrimary,
                        ),
                      )
                    : Text(
                        receive > 0
                            ? t.withdraw.submitAmount(
                                amount: walletAmount(receive),
                              )
                            : t.withdraw.submit,
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _message(Object error) {
    final text = error.toString();

    return text.length > 120 ? '${text.substring(0, 120)}…' : text;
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

class _FormNotice extends StatelessWidget {
  const _FormNotice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.red),
      ),
      child: Text(text, style: AppText.caption.copyWith(color: Palette.red)),
    );
  }
}

/// Fills the field with everything that can actually leave: the lower of the
/// balance and what is left of today's limit.
class _MaxButton extends StatelessWidget {
  const _MaxButton({required this.onPressed});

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
        context.t.wallet.withdraw.max,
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
