import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// The header wallet pill: coin + balance with a gold "+" that opens the
/// add-funds dialog.
class BalancePill extends ConsumerWidget {
  const BalancePill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final available = ref
        .watch(walletBalanceProvider)
        .asData
        ?.value
        .availableUsd;
    final label = available == null ? '—' : available.toStringAsFixed(2);

    return Center(
      child: Material(
        color: Palette.navy3,
        shape: const StadiumBorder(side: BorderSide(color: Palette.lineStrong)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          hoverColor: Palette.navy4,
          onTap: () => const WalletDepositRoute().push<void>(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 5, 4),
            child: Row(
              mainAxisSize: .min,
              spacing: 10,
              children: [
                CoinAmount(amount: label, size: 15),
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: .circle,
                    gradient: primaryGradient,
                  ),
                  child: const Icon(
                    Icons.add,
                    size: 16,
                    color: Palette.onPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
