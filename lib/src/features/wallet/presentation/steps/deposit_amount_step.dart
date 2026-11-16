import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/cents_input_formatter.dart';
import 'package:playchess2earn/src/features/responsible/integration/providers.dart';
import 'package:playchess2earn/src/features/responsible/integration/refusal_adapter.dart';
import 'package:playchess2earn/src/features/responsible/integration/widgets.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/deposit_bits.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_network_row.dart';

const _presets = [10, 25, 50, 100];

/// Step 1 — how much, on which chain, in which token.
///
/// The amount is a promise, not a limit: it is what the next screens compare
/// against so an underpayment can be named. Whatever actually arrives is
/// credited in full regardless.
class DepositAmountStep extends HookConsumerWidget {
  const DepositAmountStep({
    super.key,
    required this.networks,
    required this.onOpened,
    this.prefillUsd,
    this.initialNetwork,
    this.initialToken,
  });

  final List<WalletNetworkInfo> networks;
  final ValueChanged<WalletDepositIntent> onOpened;

  /// What a caller already knows the user is short by. Seeds the field so an
  /// "add funds" prompt asks for the amount that unblocks them, rather than
  /// making them work it out against the default.
  final double? prefillUsd;

  /// The chain and token to start on — those of the request being topped up,
  /// so the rest goes where the first part went.
  final WalletNetwork? initialNetwork;
  final WalletToken? initialToken;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet;

    final network = useState(
      networks.any((n) => n.network == initialNetwork)
          ? initialNetwork!
          : networks.preferredNetwork,
    );

    final token = useState(initialToken ?? WalletToken.usdt);
    final amountController = useTextEditingController(
      text: prefillUsd == null ? '25' : prefillUsd!.toStringAsFixed(2),
    );
    final isSubmitting = useState(false);
    final error = useState<String?>(null);

    useListenable(amountController);

    final info = networks.firstWhere((n) => n.network == network.value);
    final addressAsync = ref.watch(walletDepositAddressProvider(network.value));
    final minimum = addressAsync.asData?.value.minDepositUsd ?? 0;

    // The player's own cap rides along with the address this step already
    // awaits, so the bar and the over-limit banner cost no extra request.
    final limit = addressAsync.asData?.value.responsible;
    final isLimitReached = limit?.isReached ?? false;
    // A break closes deposits too (`ResponsibleEnforcementService.depositRefusal`
    // checks it before any cap), so the form has to say so rather than let the
    // request come back 423.
    final activeBreak = ref.watch(responsibleProvider).value?.activeBreak;

    final amount = double.tryParse(amountController.text.trim()) ?? 0;
    final isBelowMinimum = amount > 0 && amount < minimum;
    final isOverLimit =
        limit != null && !isLimitReached && amount > limit.remainingUsd;
    final canSubmit =
        amount > 0 &&
        !isBelowMinimum &&
        !isOverLimit &&
        !isLimitReached &&
        !isSubmitting.value;

    void reviewLimits() => context.go('/settings/responsible-play');

    Future<void> open() async {
      error.value = null;
      isSubmitting.value = true;

      try {
        final intent = await ref
            .read(walletActionsProvider.notifier)
            .openDeposit(
              network: network.value,
              token: token.value,
              expectedAmountUsd: amount,
            );

        onOpened(intent);
      } catch (failure) {
        isSubmitting.value = false;

        if (!context.mounted) return;

        error.value =
            responsibleRefusalText(context, failure) ?? t.deposit.cantOpen;
      }
    }

    if (activeBreak != null) {
      return Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          DepositHeading(
            title: t.deposit.title,
            subtitle: DepositSubtitle(t.deposit.subtitle),
          ),
          const SizedBox(height: 20),
          // No "play a casual game" here: those belong on the create-game form,
          // and offering them from inside a deposit dialog is a non-sequitur.
          RgBreakTakeover(
            kind: activeBreak.kind,
            endsAt: activeBreak.endsAt,
            onReviewBreak: reviewLimits,
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        DepositHeading(
          title: t.deposit.title,
          subtitle: DepositSubtitle(t.deposit.subtitle),
        ),
        const SizedBox(height: 20),
        _StepChoiceRow<WalletToken>(
          label: t.deposit.token,
          values: WalletToken.values,
          selected: token.value,
          labelOf: (tk) => tk == .usdt ? t.token.usdt : t.token.usdc,
          onSelect: (tk) => token.value = tk,
        ),
        const SizedBox(height: 14),
        Text(t.deposit.network, style: AppText.fieldLabel),
        const SizedBox(height: 6),
        // The time is the chain's own, as the server states it for payouts;
        // there is no fee to show, since we take none and the chain fee is the
        // sending wallet's.
        ...networks.map(
          (n) => WalletNetworkRow(
            network: n.network,
            detail: n.withdrawalEtaMinutes > 0
                ? t.deposit.networkConfirmationsEta(
                    count: n.confirmationsRequired,
                    minutes: n.withdrawalEtaMinutes,
                  )
                : t.deposit.networkConfirmations(
                    count: n.confirmationsRequired,
                  ),
            isSelected: n.network == network.value,
            onTap: () => network.value = n.network,
          ),
        ),
        const SizedBox(height: 14),
        // Dimmed rather than removed when the cap is reached: the amount field
        // is where the player's eye goes, and an empty space says nothing about
        // why nothing happens.
        Opacity(
          opacity: isLimitReached ? 0.38 : 1,
          child: IgnorePointer(
            ignoring: isLimitReached,
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                Text(t.deposit.amount, style: AppText.fieldLabel),
                const SizedBox(height: 6),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: const [CentsInputFormatter()],
                  style: AppText.body,
                  decoration: const InputDecoration(prefixText: r'$ '),
                ),
                const SizedBox(height: 10),
                Row(
                  spacing: 8,
                  children: [
                    for (final preset in _presets)
                      Expanded(
                        child: _PresetChip(
                          amount: preset,
                          isSelected: amount == preset,
                          onTap: () => amountController.text = '$preset',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (limit != null && !isLimitReached) ...[
          const SizedBox(height: 12),
          RgDepositUsage(
            period: limit.period,
            capUsd: limit.capUsd,
            usedUsd: limit.usedUsd,
            remainingUsd: limit.remainingUsd,
          ),
        ],
        if (isOverLimit) ...[
          const SizedBox(height: 12),
          RgDepositOverBanner(
            remainingUsd: limit.remainingUsd,
            onUseRemainder: () =>
                amountController.text = limit.remainingUsd.toStringAsFixed(2),
          ),
        ],
        if (limit != null && isLimitReached) ...[
          const SizedBox(height: 14),
          RgDepositReachedPanel(
            capUsd: limit.capUsd,
            usedUsd: limit.usedUsd,
            resetsAt: limit.resetsAt,
            setAt: limit.setAt,
            onReviewLimits: reviewLimits,
          ),
        ],
        const SizedBox(height: 14),
        _CreditedPanel(amount: amount),
        const SizedBox(height: 8),
        Text(
          t.deposit.minimum(amount: walletAmount(minimum)),
          style: AppText.caption.copyWith(
            color: isBelowMinimum ? Palette.red : Palette.inkFaint,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          t.deposit.confirmationsNote(count: info.confirmationsRequired),
          style: AppText.caption.copyWith(color: Palette.inkFaint),
        ),
        if (limit != null) ...[
          const SizedBox(height: 8),
          GestureDetector(
            onTap: reviewLimits,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${context.t.responsible.deposit.footnote} '),
                  TextSpan(
                    text: context.t.responsible.deposit.reviewLimits,
                    style: AppText.captionStrong.copyWith(
                      color: Palette.yellow,
                    ),
                  ),
                ],
              ),
              style: AppText.caption.copyWith(color: Palette.inkFaint),
            ),
          ),
        ],
        if (error.value != null) ...[
          const SizedBox(height: 12),
          Text(
            error.value!,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ],
        const SizedBox(height: 18),
        GoldButton(
          expand: true,
          onPressed: canSubmit ? open : null,
          child: isSubmitting.value
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Palette.onPrimary,
                  ),
                )
              : Text(t.deposit.continueLabel),
        ),
      ],
    );
  }
}

/// We take no cut of a deposit, so this states the full amount rather than
/// netting anything off it — the chain fee is paid by the sending wallet, out
/// of its own balance, and never comes out of what is credited here.
class _CreditedPanel extends StatelessWidget {
  const _CreditedPanel({required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet.deposit;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.yellowFill12,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Row(
        crossAxisAlignment: .end,
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(t.credited, style: AppText.captionStrong),
                Text(
                  t.creditedNote,
                  style: AppText.caption.copyWith(color: Palette.inkFaint),
                ),
              ],
            ),
          ),
          Text(
            walletAmount(amount),
            style: AppText.h2.copyWith(color: Palette.yellow),
          ),
        ],
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.amount,
    required this.isSelected,
    required this.onTap,
  });

  final int amount;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: .center,
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellowFill12 : Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: isSelected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Text(
          '\$$amount',
          style: AppText.captionStrong.copyWith(
            color: isSelected ? Palette.yellow : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}

class _StepChoiceRow<T> extends StatelessWidget {
  const _StepChoiceRow({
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
        Text(label, style: AppText.fieldLabel),
        const SizedBox(height: 6),
        Row(
          spacing: 8,
          children: [
            for (final value in values)
              Expanded(
                child: _StepChip(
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

class _StepChip extends StatelessWidget {
  const _StepChip({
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
