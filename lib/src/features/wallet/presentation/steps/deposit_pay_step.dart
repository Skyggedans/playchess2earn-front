import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/wallet/application/network_mode_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/deposit_bits.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/withdrawal_kyc_hint.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Step 2 — the address, the exact amount, and a calm wait.
///
/// The countdown is on the request, not the address: the address is permanent
/// and anything sent to it is credited whether this reaches zero or not.
class DepositPayStep extends HookConsumerWidget {
  const DepositPayStep({super.key, required this.intent, this.sendUsd});

  final WalletDepositIntent intent;

  /// What to ask for when it is not the request's own amount — the rest of an
  /// underpayment, sent to the same request while its window is open.
  final double? sendUsd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.wallet;
    final isTestnet = ref.watch(walletNetworkModeProvider).value == .testnet;

    final now = useState(DateTime.now());

    useInterval(() => now.value = DateTime.now(), const Duration(seconds: 1));

    final left = intent.expiresAt.difference(now.value);
    final amountUsd = sendUsd ?? intent.expectedAmountUsd;

    // "Send only USDC on Ethereum Sepolia (test)" on the test site (EG-852).
    final networkLabel = switch (intent.network) {
      .eth when isTestnet => t.networkChainTestnet.eth,
      .trx when isTestnet => t.networkChainTestnet.trx,
      .eth => t.network.eth,
      .trx => t.network.trx,
    };

    final tokenLabel = intent.token == .usdt ? t.token.usdt : t.token.usdc;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        DepositHeading(
          title: t.deposit.payTitle,
          subtitle: DepositSubtitle(
            t.deposit.paySubtitle(token: tokenLabel, network: networkLabel),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: AppRadii.brMd,
            ),
            child: QrImageView(
              data: intent.address,
              size: 168,
              backgroundColor: Colors.white,
              padding: EdgeInsets.zero,
            ),
          ),
        ),
        const SizedBox(height: 16),
        DepositCopyField(value: intent.address, copyLabel: t.deposit.copy),
        const SizedBox(height: 10),
        Row(
          spacing: 12,
          children: [
            Text(
              t.deposit.sendExactly,
              style: AppText.bodyDim.copyWith(fontSize: 13),
            ),
            Expanded(
              child: Text(
                walletAmount(amountUsd),
                style: AppText.h3.copyWith(color: Palette.yellow),
                textAlign: .end,
              ),
            ),
            // The bare number, which is what a wallet's amount field takes.
            DepositCopyButton(
              value: amountUsd.toStringAsFixed(2),
              label: t.deposit.copyAmount,
            ),
          ],
        ),
        // Said here, beside the money going in, so the check is no surprise
        // when it comes out (EG-845).
        const WithdrawalKycHint(),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: .spaceBetween,
          spacing: 12,
          children: [
            DepositStatusPill(tone: .pending, label: t.deposit.waiting),
            Flexible(
              child: Text(
                t.deposit.validFor(time: _clock(left)),
                style: AppText.caption.copyWith(color: Palette.inkFaint),
                overflow: .ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          t.deposit.watching,
          style: AppText.caption.copyWith(color: Palette.inkFaint),
        ),
        if (intent.unmatchedDeposits.isNotEmpty) ...[
          const SizedBox(height: 14),
          DepositStrayNotice(deposits: intent.unmatchedDeposits),
        ],
      ],
    );
  }

  String _clock(Duration left) {
    if (left.isNegative) return '0:00';

    final seconds = left.inSeconds % 60;

    return '${left.inMinutes}:${seconds.toString().padLeft(2, '0')}';
  }
}
