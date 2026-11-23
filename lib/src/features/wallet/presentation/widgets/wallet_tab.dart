import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_balance_section.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_movements_section.dart';

/// The Wallet tab — everything about the player's money on one tab (EG-813),
/// the Balance and Wallet tabs merged.
///
/// Top to bottom: the balance card with Add funds and Withdraw funds, the
/// winnings / losses / refunds / referral figures, the AI analysis credits,
/// the 30-day curve, the ledger with its filters and export, then the crypto
/// deposits and withdrawals with theirs and the no-KYC withdrawal limit. The
/// two halves load on their own, so one that fails leaves the other standing.
///
/// Own-profile only (the profile page registers it `if (isOwn)`); a signed-out
/// visitor of `/@me` is shown a sign-in hint.
class WalletTab extends StatelessWidget {
  const WalletTab({super.key, required this.userId});

  final int? userId;

  @override
  Widget build(BuildContext context) {
    final t = context.t.wallet;

    if (userId == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Center(child: PfMuted(t.walletTab.signIn)),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          const WalletBalanceSection(),
          const SizedBox(height: 18),
          const WalletMovementsSection(),
          Text(
            t.balanceTab.disclaimer,
            style: AppText.caption.copyWith(
              color: Palette.inkFaint,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
