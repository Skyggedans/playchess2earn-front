import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_fields.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

/// Settings → Payments: the standing auto-withdrawal instruction, read from and
/// written to the server. Nothing here is local state — the switch used to flip
/// a `useState` and forget it, which promised a payout the platform never made.
class PaymentsSection extends ConsumerWidget {
  const PaymentsSection({super.key, required this.onOpenResponsiblePlay});

  final VoidCallback onOpenResponsiblePlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.payments;
    final configAsync = ref.watch(walletAutoWithdrawalProvider);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        SettingsCard(
          title: t.title,
          children: [
            configAsync.when(
              data: (config) => _AutoWithdraw(config: config),
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: PfSpinner()),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: PfMuted(context.t.settings.loadFailed),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        SettingsCard(
          title: t.limitsTitle,
          trailing: Text(
            t.limitsHint,
            style: AppText.caption.copyWith(color: Palette.inkFaint),
          ),
          children: [
            SettingsRow(
              label: t.limits,
              description: t.limitsDesc,
              hasDivider: false,
              control: GhostButton(
                onPressed: onOpenResponsiblePlay,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Text(
                  t.openResponsiblePlay,
                  style: AppText.captionStrong,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The switch, its threshold and its destination.
///
/// The destination is a choice among addresses the server has already paid this
/// user at, never a free-form field: with no 2FA on the account, a typed payout
/// address would let a stolen session redirect the balance. With no such address
/// yet, the switch cannot be turned on at all.
class _AutoWithdraw extends HookConsumerWidget {
  const _AutoWithdraw({required this._config});

  final WalletAutoWithdrawal _config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.payments;

    final addresses = _config.availableAddresses;
    final hasDestination = addresses.isNotEmpty;

    final isOn = useState(_config.isEnabled);
    final destination = useState(
      _config.toAddress ?? (hasDestination ? addresses.first.address : null),
    );

    final thresholdController = useTextEditingController(
      text: (_config.thresholdUsd ?? _config.minThresholdUsd).toStringAsFixed(
        0,
      ),
    );

    final error = useState<String?>(null);

    useListenable(thresholdController);

    final threshold = double.tryParse(thresholdController.text.trim()) ?? 0;
    final isBelowMinimum = threshold < _config.minThresholdUsd;

    Future<void> save() async {
      final address = destination.value;

      if (address == null) return;

      final picked = addresses.firstWhere((a) => a.address == address);

      try {
        await ref
            .read(walletActionsProvider.notifier)
            .saveAutoWithdrawal(
              isEnabled: isOn.value,
              thresholdUsd: threshold,
              network: picked.network,
              token: picked.token,
              toAddress: picked.address,
            );

        error.value = null;
      } catch (_) {
        error.value = t.autoWithdrawSaveFailed;
      }
    }

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        SettingsRow(
          label: t.autoWithdraw,
          description: t.autoWithdrawDesc(threshold: thresholdController.text),
          hasDivider: isOn.value && hasDestination,
          control: SettingsToggle(
            isOn: isOn.value && hasDestination,
            onChanged: hasDestination
                ? (v) {
                    isOn.value = v;
                    save();
                  }
                : null,
          ),
        ),
        if (!hasDestination)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 10),
            child: PfMuted(t.autoWithdrawNeedsHistory),
          ),
        if (isOn.value && hasDestination) ...[
          const SizedBox(height: 12),
          SettingsFieldLabel(text: t.destination),
          SettingsSelect(
            options: [
              for (final a in addresses) (a.address, _addressLabel(context, a)),
            ],
            selected: destination.value!,
            onSelect: (v) {
              destination.value = v;
              save();
            },
          ),
          const SizedBox(height: 12),
          SettingsFieldLabel(text: t.threshold),
          SettingsTextField(
            controller: thresholdController,
            keyboardType: TextInputType.number,
            onSubmitted: (_) => save(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              t.thresholdMin(
                amount: _config.minThresholdUsd.toStringAsFixed(2),
              ),
              style: AppText.caption.copyWith(
                color: isBelowMinimum ? Palette.red : Palette.inkFaint,
              ),
            ),
          ),
        ],
        if (error.value != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              error.value!,
              style: AppText.caption.copyWith(color: Palette.red),
            ),
          ),
      ],
    );
  }
}

String _addressLabel(BuildContext context, WalletPayoutAddress address) {
  final w = context.t.wallet;

  final network = switch (address.network) {
    .eth => w.network.eth,
    .trx => w.network.trx,
  };

  final token = switch (address.token) {
    .usdt => w.token.usdt,
    .usdc => w.token.usdc,
  };

  return '$network · $token · ${address.address}';
}
