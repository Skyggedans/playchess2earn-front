import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Opens the deposit dialog — pick a network, then send USDT/USDC to the shown
/// address.
Future<void> showWalletDepositDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const WalletDepositDialog(),
);

class WalletDepositDialog extends ConsumerWidget {
  const WalletDepositDialog({super.key});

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
            crossAxisAlignment: .start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(t.deposit.title, style: AppText.h2)),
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
              const SizedBox(height: 4),
              Text(
                t.deposit.subtitle,
                style: AppText.bodyDim.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 18),
              networksAsync.when(
                data: (networks) => networks.isEmpty
                    ? PfMuted(t.deposit.noNetworks)
                    : _NetworkPicker(networks: networks),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: PfSpinner()),
                ),
                error: (_, _) => PfMuted(t.deposit.cantLoad),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The chain picker plus the address for whatever is selected. Only the networks
/// the backend advertises are offered — asking for a disabled one is a rejected
/// request, so it must not be reachable from the UI.
class _NetworkPicker extends HookConsumerWidget {
  const _NetworkPicker({required this.networks});

  final List<WalletNetworkInfo> networks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = useState(networks.preferredNetwork);

    final addressAsync = ref.watch(
      walletDepositAddressProvider(selected.value),
    );

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _NetworkSegment(
          networks: networks,
          selected: selected.value,
          onSelect: (network) => selected.value = network,
        ),
        const SizedBox(height: 18),
        addressAsync.when(
          data: (address) => _DepositAddressBlock(address: address),
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: PfSpinner()),
          ),
          error: (_, _) => PfMuted(context.t.wallet.deposit.cantLoad),
        ),
      ],
    );
  }
}

class _NetworkSegment extends StatelessWidget {
  const _NetworkSegment({
    required this.networks,
    required this.selected,
    required this.onSelect,
  });

  final List<WalletNetworkInfo> networks;
  final WalletNetwork selected;
  final ValueChanged<WalletNetwork> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;

    return Row(
      spacing: 8,
      children: [
        for (final info in networks)
          Expanded(
            child: _SegmentChip(
              label: switch (info.network) {
                .eth => t.network.eth,
                .trx => t.network.trx,
              },
              isSelected: info.network == selected,
              onTap: () => onSelect(info.network),
            ),
          ),
      ],
    );
  }
}

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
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
        padding: const EdgeInsets.symmetric(vertical: 11),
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

class _DepositAddressBlock extends StatelessWidget {
  const _DepositAddressBlock({required this.address});

  final WalletDepositAddress address;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;

    final networkLabel = switch (address.network) {
      .eth => t.network.eth,
      .trx => t.network.trx,
    };

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: AppRadii.brMd,
            ),
            child: QrImageView(
              data: address.address,
              size: 168,
              backgroundColor: Colors.white,
              padding: EdgeInsets.zero,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          t.deposit.sendNote(network: networkLabel),
          style: AppText.bodyDim.copyWith(fontSize: 12.5),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: Palette.navy3,
            borderRadius: AppRadii.brMd,
            border: Border.all(color: Palette.line),
          ),
          child: SelectableText(
            address.address,
            style: AppText.body.copyWith(
              fontFamily: 'monospace',
              fontSize: 12.5,
            ),
          ),
        ),
        const SizedBox(height: 12),
        GhostButton(
          expand: true,
          onPressed: () {
            Clipboard.setData(ClipboardData(text: address.address));
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(t.deposit.copied)));
          },
          child: Row(
            mainAxisSize: .min,
            mainAxisAlignment: .center,
            children: [
              const Icon(Icons.copy_rounded, size: 16),
              const SizedBox(width: 6),
              Text(t.deposit.copy),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          t.deposit.confirmations(count: address.confirmationsRequired),
          style: AppText.caption.copyWith(color: Palette.inkFaint),
        ),
      ],
    );
  }
}
