import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/wallet/application/network_mode_provider.dart';

/// The test-money site's permanent mark (EG-852): on a deployment whose chains
/// carry test coins, a strip above every page saying nothing here is real.
///
/// It wraps the whole app, not the shell, so the landing, the game page and
/// every dialog sit under it too. Anywhere else it is [child] alone, untouched.
class TestMoneyRibbon extends ConsumerWidget {
  const TestMoneyRibbon({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTestnet = ref.watch(walletNetworkModeProvider).value == .testnet;

    if (!isTestnet) return child;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Material(
          key: E2eKeys.testMoneyRibbon,
          color: Palette.caution,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Text(
                context.t.wallet.testSite.ribbon,
                textAlign: .center,
                style: AppText.captionStrong.copyWith(color: Palette.onPrimary),
              ),
            ),
          ),
        ),
        // The strip already took the status bar; the page must not pad for it
        // a second time.
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}
