import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';

final _trcAddress = RegExp(r'^T[1-9A-HJ-NP-Za-km-z]{25,40}$');
final _evmAddress = RegExp(r'^0x[0-9a-fA-F]{40}$');

/// Opens the withdrawal form. [availableUsd] gates and previews the amount.
Future<void> showWalletWithdrawDialog(
  BuildContext context, {
  required double availableUsd,
}) => showDialog<void>(
  context: context,
  builder: (_) => WalletWithdrawDialog(availableUsd: availableUsd),
);

class WalletWithdrawDialog extends ConsumerWidget {
  const WalletWithdrawDialog({super.key, required this.availableUsd});

  final double availableUsd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet;

    final networksAsync = ref.watch(walletNetworksProvider);

    return Dialog(
      backgroundColor: Palette.navy2,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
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
                t.withdraw.available(amount: walletAmount(availableUsd)),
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
                        availableUsd: availableUsd,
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

    final amount = double.tryParse(amountController.text.trim()) ?? 0;
    final canSubmit =
        amount > 0 && amount <= availableUsd && !isSubmitting.value;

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
        await ref
            .read(walletActionsProvider.notifier)
            .withdraw(
              network: network.value,
              token: token.value,
              toAddress: address,
              amount: amount,
            );

        if (!context.mounted) return;

        Navigator.of(context).pop();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(t.withdraw.queued)));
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
          decoration: const InputDecoration(prefixText: r'$ '),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Text(
              t.withdraw.receive,
              style: AppText.bodyDim.copyWith(fontSize: 13),
            ),
            Text(walletAmount(amount), style: AppText.bodyStrong),
          ],
        ),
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
                    : Text(t.withdraw.submit),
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
