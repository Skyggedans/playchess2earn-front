import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/sections/create_game_form.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/sections/footer_section.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/sections/hero_section.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/sections/live_section.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/sections/lobby_section.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/sections/mission_section.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/sections/stats_section.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/sections/why_play_section.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// Page width past which the create-game form sits beside the lobby; below it
/// the two stack into one column (design breakpoint: `@media max-width:980px`).
const double _stackBreakpoint = 980;

/// The redesigned Home/Lobby page, ported from the Claude Design bundle
/// (`home.jsx`): hero, create-game rail + lobby, why-play, live games, stats,
/// then the full-width mission band and footer.
class HomeRedesignPage extends ConsumerStatefulWidget {
  const HomeRedesignPage({super.key});

  @override
  ConsumerState<HomeRedesignPage> createState() => _HomeRedesignPageState();
}

class _HomeRedesignPageState extends ConsumerState<HomeRedesignPage> {
  // TODO(balance): no wallet/balance backend exists yet — this is a local stub.
  // Wire to a real balance provider once the wallet API lands.
  double _balance = 10;

  void _addFunds() {
    showDialog<void>(
      context: context,
      barrierColor: const Color(0xB3050816),
      builder: (_) => _AddFundsModal(
        onAdd: (v) {
          setState(() => _balance += v);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Added $v to your balance')));
        },
      ),
    );
  }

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
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked = constraints.maxWidth < _stackBreakpoint;

                      return Column(
                        crossAxisAlignment: .stretch,
                        children: [
                          HeroSection(nickname: nickname, stacked: stacked),
                          _grid(stacked: stacked),
                          const WhyPlaySection(),
                          const LiveSection(),
                          const StatsSection(),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            const MissionSection(),
            const FooterSection(),
          ],
        ),
      ),
    );
  }

  Widget _grid({required bool stacked}) {
    final form = CreateGameForm(balance: _balance, onAddFunds: _addFunds);
    final lobby = LobbySection(balance: _balance);

    if (stacked) {
      return Column(
        crossAxisAlignment: .stretch,
        children: [form, const SizedBox(height: 22), lobby],
      );
    }

    return Row(
      crossAxisAlignment: .start,
      children: [
        SizedBox(width: 360, child: form),
        const SizedBox(width: 22),
        Expanded(child: lobby),
      ],
    );
  }
}

/// `AddFundsModal` (`home.jsx`) — a small deposit dialog with demo top-ups.
class _AddFundsModal extends StatelessWidget {
  const _AddFundsModal({required this.onAdd});

  final ValueChanged<int> onAdd;

  @override
  Widget build(BuildContext context) {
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
              const Text(
                'Add funds',
                style: TextStyle(
                  fontFamily: kDisplayFontFamily,
                  fontSize: 22,
                  color: Palette.ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Top up effortlessly with USDT or USDC. Copy your wallet '
                'address and include your nickname in the memo.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Palette.inkDim,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  for (final v in [10, 25, 50]) ...[
                    if (v != 10) const SizedBox(width: 8),
                    Expanded(
                      child: GhostButton(
                        expand: true,
                        onPressed: () {
                          onAdd(v);
                          Navigator.of(context).pop();
                        },
                        child: Row(
                          mainAxisSize: .min,
                          mainAxisAlignment: .center,
                          children: [
                            const Text('+'),
                            const SizedBox(width: 4),
                            Coin(size: 12, color: Palette.ink),
                            Text(' $v'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
