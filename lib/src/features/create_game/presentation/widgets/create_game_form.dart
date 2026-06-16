import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';

/// "Create a game" form (Play for Money). A thin orchestrator: it watches
/// [newGameDraftProvider] and hands the current [Game] plus the notifier's
/// `update` to each sub-section. Submission lives in [StartGameSection], which
/// creates the game and navigates to it.
class CreateGameForm extends ConsumerWidget {
  const CreateGameForm({
    super.key,
    required this._balance,
    required this._onAddFunds,
  });

  final double _balance;
  final VoidCallback _onAddFunds;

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
              spacing: 16,
              children: [
                BalanceAndStakeSection(
                  game: game,
                  onGameUpdated: draft.update,
                  balance: _balance,
                  onAddFunds: _onAddFunds,
                ),
                ModeAndSideSection(game: game, onGameUpdated: draft.update),
                TimeControlSection(game: game, onGameUpdated: draft.update),
                FairPlaySection(game: game, onGameUpdated: draft.update),
                OpponentRatingSection(game: game, onGameUpdated: draft.update),
                StartGameSection(
                  game: game,
                  balance: _balance,
                  onAddFunds: _onAddFunds,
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
            style: AppText.display.copyWith(fontSize: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.t.home.cg.smartDefaults,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: AppText.captionFaint,
            ),
          ),
        ],
      ),
    );
  }
}
