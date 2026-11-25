import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/wallet/application/network_mode_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

/// One selectable network, as both the deposit and the withdrawal forms draw
/// it: a radio dot, the token standard with the chain it runs on beside it, and
/// on the right whatever the form knows about moving money there — a payout's
/// fee and time, or a deposit's confirmations.
///
/// On the test-money site the chain reads as its testnet — Sepolia, Nile — and
/// says it is a test (EG-852), so nobody sends real coins to a test address.
class WalletNetworkRow extends ConsumerWidget {
  const WalletNetworkRow({
    super.key,
    required this.network,
    required this.detail,
    required this.isSelected,
    required this.onTap,
  });

  final WalletNetwork network;

  /// The right-hand line, already worded by the form that knows its facts.
  final String detail;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet;
    final isTestnet = ref.watch(walletNetworkModeProvider).value == .testnet;

    final name = switch (network) {
      .eth => t.networkName.eth,
      .trx => t.networkName.trx,
    };

    final chain = switch (network) {
      .eth when isTestnet => t.networkChainTestnet.eth,
      .trx when isTestnet => t.networkChainTestnet.trx,
      .eth => t.networkChain.eth,
      .trx => t.networkChain.trx,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.brMd,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Palette.yellowFill12 : Palette.navy1,
            borderRadius: AppRadii.brMd,
            border: Border.all(
              color: isSelected ? Palette.lineStrong : Palette.line,
            ),
          ),
          child: Row(
            spacing: 10,
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: .circle,
                  border: Border.all(
                    color: isSelected ? Palette.yellow : Palette.inkFaint,
                    width: isSelected ? 5 : 1.5,
                  ),
                ),
              ),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: .center,
                  children: [
                    Text(
                      name,
                      style: AppText.bodyStrong.copyWith(fontSize: 13),
                    ),
                    Text(chain, style: AppText.captionFaint),
                  ],
                ),
              ),
              // Flexible, so on a phone the line wraps instead of pushing the
              // row past the dialog's edge.
              Flexible(
                child: Text(
                  detail,
                  textAlign: .end,
                  style: AppText.captionFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
