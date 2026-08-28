import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/game/integration/board_position_adapter.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// What the arena is playing right now.
///
/// Board 1 is the top of the standings by construction — the allocator hands
/// out the lowest free number — so the natural order is already the interesting
/// one, and a spectator scrolling from the top is watching the leaders.
class BoardsBlock extends ConsumerWidget {
  const BoardsBlock({
    super.key,
    required this._tournamentId,
    this._status = .running,
  });

  final String _tournamentId;

  /// Decides what an empty grid means: nothing has started yet, or it is all
  /// over. The block used to vanish silently in both cases.
  final TournamentStatus _status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.boards;
    final boards = ref.watch(tournamentBoardsProvider(_tournamentId)).value;

    if (boards == null) return const SizedBox.shrink();

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Text(t.title, style: AppText.h3),
              const Spacer(),
              Pill(child: Text(t.inPlay(count: boards.length))),
            ],
          ),
          const SizedBox(height: 16),
          if (boards.isEmpty)
            EmptyState.line(
              _status.isTerminal ? t.emptyFinished : t.emptyUpcoming,
              padding: const EdgeInsets.symmetric(vertical: 24),
            )
          else
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: boards
                  .map(
                    (board) => _BoardCard(
                      board: board,
                      onTap: () => GameRoute(board.gameId).go(context),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _BoardCard extends StatelessWidget {
  const _BoardCard({required this.board, required this.onTap});

  final TournamentBoard board;
  final VoidCallback onTap;

  static const double _size = 232;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.boards;
    final fen = board.fen;

    return SizedBox(
      width: _size,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.brMd,
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            Row(
              children: [
                Text(
                  t.boardNumber(number: board.boardNumber),
                  style: AppText.captionStrong,
                ),
                const Spacer(),
                Text(t.watch, style: AppText.captionFaint),
              ],
            ),
            const SizedBox(height: 8),
            _PlayerLine(player: board.black, board: board, side: .black),
            const SizedBox(height: 6),
            // A board with no position yet is a pairing the game has not opened
            // — a placeholder square reads better than a start position that is
            // not what they are playing.
            if (fen == null)
              Container(
                height: _size,
                decoration: BoxDecoration(
                  color: Palette.navy3,
                  borderRadius: AppRadii.brSm,
                ),
              )
            else
              SizedBox(
                height: _size,
                child: IgnorePointer(
                  child: RawBoard(
                    gameState: positionStateFromFen(fen, id: board.gameId),
                    isPreview: true,
                  ),
                ),
              ),
            const SizedBox(height: 6),
            _PlayerLine(player: board.white, board: board, side: .white),
          ],
        ),
      ),
    );
  }
}

class _PlayerLine extends StatelessWidget {
  const _PlayerLine({
    required this.player,
    required this.board,
    required this.side,
  });

  final TournamentBoardPlayer player;
  final TournamentBoard board;
  final GameSide side;

  @override
  Widget build(BuildContext context) {
    // Rendered once from the server's stamp rather than ticked: this is a grid
    // of boards, and a timer per card would rebuild the whole thing every
    // second to move numbers nobody is reading closely.
    final remaining = board.remainingFor(side, DateTime.now());

    return Row(
      children: [
        UserAvatar(avatarUrl: player.avatarUrl, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            player.nickname,
            style: AppText.captionStrong,
            overflow: .ellipsis,
          ),
        ),
        if (player.rank != null) ...[
          Text('#${player.rank}', style: AppText.captionFaint),
          const SizedBox(width: 8),
        ],
        Text('${player.points}', style: AppText.captionMedium),
        if (board.turn != null) ...[
          const SizedBox(width: 8),
          Text(
            formatCountdown(remaining),
            style: AppText.captionStrong.copyWith(
              color: board.turn == side ? Palette.yellow : Palette.inkFaint,
            ),
          ),
        ],
      ],
    );
  }
}
