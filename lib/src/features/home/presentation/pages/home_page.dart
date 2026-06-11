import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// The Home/Lobby page: hero, create-game rail + lobby, why-play, live games,
/// stats, then the full-width mission band and footer.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  // TODO(balance): no wallet/balance backend exists yet — this is a local stub.
  // Wire to a real balance provider once the wallet API lands.
  final double _balance = 10;

  void _addFunds() => const AddFundsRoute().push<void>(context);

  @override
  Widget build(BuildContext context) {
    final nickname =
        ref.watch(currentUserProvider).value?.nickname ?? 'winged004';

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            // Centered content column (`.hp`, max-width 1320, side padding).
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1320),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 40),
                  // Stack the hero + form/lobby into one column on compact and
                  // medium windows; lay them out side by side once we have room
                  // (expanded and up).
                  child: Adaptive(
                    compact: (_) => _HomeContent(
                      nickname: nickname,
                      stacked: true,
                      balance: _balance,
                      onAddFunds: _addFunds,
                    ),
                    expanded: (_) => _HomeContent(
                      nickname: nickname,
                      stacked: false,
                      balance: _balance,
                      onAddFunds: _addFunds,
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
/// live and stats blocks. [stacked] collapses the hero and grid into a single
/// column on narrow windows.
class _HomeContent extends StatelessWidget {
  const _HomeContent({
    required this.nickname,
    required this.stacked,
    required this.balance,
    required this.onAddFunds,
  });

  final String nickname;
  final bool stacked;
  final double balance;
  final VoidCallback onAddFunds;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        HeroBlock(nickname: nickname, stacked: stacked),
        LobbyBlock(balance: balance, stacked: stacked, onAddFunds: onAddFunds),
        const WhyPlayBlock(),
        const LiveBlock(),
        const StatsBlock(),
      ],
    );
  }
}
