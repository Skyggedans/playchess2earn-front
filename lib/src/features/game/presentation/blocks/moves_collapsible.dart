import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/history_block.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_controls.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/move_strip.dart';

/// `MovesCollapsible` — the tablet rail's move history, folded by default into
/// the one sideways row the phone has (`mobile.jsx` 356-380): the full table
/// grew with every move and pushed the chat and the spectators down the rail.
/// Expand opens the full [HistoryBlock]; the controls stay on the folded row.
class MovesCollapsible extends HookConsumerWidget {
  const MovesCollapsible({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.gameHistory;
    final isExpanded = useState(false);

    // Keeps the navigator alive for the strip, as the full table does.
    ref.watch(bishopNavigatorProvider(_gameId));

    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;

    if (gameState == null) return const SizedBox.shrink();

    if (isExpanded.value) {
      return Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.moves, style: AppText.captionStrong)),
              TextButton.icon(
                key: E2eKeys.gameMovesCollapse,
                onPressed: () => isExpanded.value = false,
                icon: const Icon(Icons.chevron_left, size: 16),
                label: Text(l10n.collapse),
              ),
            ],
          ),
          HistoryBlock(gameId: _gameId),
        ],
      );
    }

    final hasControls =
        (gameState.status?.isLive ?? false) && !gameState.isSpectator;

    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 4),
            child: Row(
              children: [
                Expanded(
                  child: MoveStrip(
                    gameId: _gameId,
                    history: gameState.history,
                    emptyText: l10n.noMovesYet,
                  ),
                ),
                TextButton(
                  key: E2eKeys.gameMovesExpand,
                  onPressed: () => isExpanded.value = true,
                  style: TextButton.styleFrom(foregroundColor: Palette.yellow),
                  child: Row(
                    mainAxisSize: .min,
                    children: [
                      Text(l10n.expand),
                      const Icon(Icons.chevron_right, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (hasControls) ...[
            Container(height: 1, color: Palette.line),
            GameControls(gameId: _gameId, style: .menu),
          ],
        ],
      ),
    );
  }
}
