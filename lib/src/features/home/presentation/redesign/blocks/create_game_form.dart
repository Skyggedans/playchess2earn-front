import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/blocks/create_game_form/balance_and_stake_section.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/blocks/create_game_form/fair_play_section.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/blocks/create_game_form/mode_and_side_section.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/blocks/create_game_form/opponent_rating_section.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/blocks/create_game_form/start_game_section.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/blocks/create_game_form/time_control_section.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';

/// `.cg` — "Create a game" form (Play for Money), redesigned per the bundle's
/// `home-form.jsx`. It is a thin orchestrator: it watches the shared
/// [newGameDraftProvider] and hands the current [Game] plus the notifier's
/// `update` to each sub-section, mirroring `PlayForMoneyCard`. Submission lives
/// in [StartGameSection], which creates the game and navigates to it.
class CreateGameForm extends ConsumerWidget {
  const CreateGameForm({
    super.key,
    required this.balance,
    required this.onAddFunds,
  });

  final double balance;
  final VoidCallback onAddFunds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(newGameDraftProvider);
    final draft = ref.read(newGameDraftProvider.notifier);

    return SurfaceCard(
      clip: true,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          const _Head(),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: .stretch,
              mainAxisSize: .min,
              children: [
                BalanceAndStakeSection(
                  game: game,
                  onGameUpdated: draft.update,
                  balance: balance,
                  onAddFunds: onAddFunds,
                ),
                const SizedBox(height: 16),
                ModeAndSideSection(game: game, onGameUpdated: draft.update),
                const SizedBox(height: 16),
                TimeControlSection(game: game, onGameUpdated: draft.update),
                const SizedBox(height: 16),
                FairPlaySection(game: game, onGameUpdated: draft.update),
                const SizedBox(height: 16),
                OpponentRatingSection(game: game, onGameUpdated: draft.update),
                const SizedBox(height: 16),
                StartGameSection(
                  game: game,
                  balance: balance,
                  onAddFunds: onAddFunds,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          Text(
            context.t.home.cg.title,
            style: const TextStyle(
              fontFamily: kDisplayFontFamily,
              fontSize: 19,
              color: Palette.ink,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.t.home.cg.smartDefaults,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Palette.inkFaint),
            ),
          ),
        ],
      ),
    );
  }
}
