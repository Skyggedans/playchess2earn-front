import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// The Home/Lobby page: hero, create-game rail + lobby, why-play, live games,
/// stats, then the full-width mission band and footer.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Null while the session is still resolving. The hero greets without a
    // name rather than borrowing the mockup's.
    final nickname = ref.watch(currentUserProvider).value?.nickname;

    final balance =
        ref.watch(walletBalanceProvider).asData?.value.availableUsd ?? 0;

    void addFunds() => const WalletDepositRoute().push<void>(context);

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            // Centered content column (`.hp`) — the shared content cap + inset.
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppLayout.contentMaxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppLayout.contentSidePadding,
                    0,
                    AppLayout.contentSidePadding,
                    AppLayout.contentBottomPadding,
                  ),
                  // Stack the hero + form/lobby into one column on compact and
                  // medium windows; lay them out side by side once we have room
                  // (expanded and up).
                  child: Adaptive(
                    compact: (_) => _HomeContent(
                      nickname: nickname,
                      stacked: true,
                      balance: balance,
                      onAddFunds: addFunds,
                    ),
                    expanded: (_) => _HomeContent(
                      nickname: nickname,
                      stacked: false,
                      balance: balance,
                      onAddFunds: addFunds,
                    ),
                  ),
                ),
              ),
            ),
            const MissionBlock(),
            const FooterBlock(),
          ],
        ),
      ),
    );
  }
}

/// The centered content column: hero, the form/lobby grid, then the why-play,
/// live and stats blocks. [_stacked] collapses the hero and grid into a single
/// column on narrow windows.
class _HomeContent extends StatelessWidget {
  const _HomeContent({
    required this._nickname,
    required this._stacked,
    required this._balance,
    required this._onAddFunds,
  });

  final String? _nickname;
  final bool _stacked;
  final double _balance;
  final VoidCallback _onAddFunds;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        HeroBlock(nickname: _nickname, stacked: _stacked),
        LobbyBlock(
          balance: _balance,
          stacked: _stacked,
          onAddFunds: _onAddFunds,
        ),
        const WhyPlayBlock(),
        const LiveBlock(),
        const StatsBlock(),
      ],
    );
  }
}
