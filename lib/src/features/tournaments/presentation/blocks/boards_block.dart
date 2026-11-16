import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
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
    final state = ref.watch(tournamentBoardsProvider(_tournamentId));
    final boards = state.value;

    // The board does not say whether its game is recorded. Under full
    // recording every game of the arena is, which is the one case a card can
    // claim; under "optional" it is each player's choice, and unknown here.
    final isRecorded =
        ref.watch(tournamentProvider(_tournamentId)).value?.recordingMode ==
        .full;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Text(t.title, style: AppText.h3),
              const Spacer(),
              if (boards != null)
                Pill(child: Text(t.inPlay(count: boards.length))),
            ],
          ),
          const SizedBox(height: 16),
          // The card keeps its frame through all three states. It used to
          // vanish outright while loading, so the section and its count in the
          // nav appeared out of nowhere a second into the page.
          //
          // No retry button: this provider refreshes itself off the arena's own
          // frames every fifteen seconds, and a button that duplicates a timer
          // already running teaches people the button does nothing.
          if (boards == null)
            state.hasError
                ? EmptyState.line(
                    t.cantLoad,
                    padding: const EdgeInsets.symmetric(vertical: 24),
                  )
                : const _Skeleton()
          else if (boards.isEmpty)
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
                      isRecorded: isRecorded,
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
  const _BoardCard({
    required this.board,
    required this.isRecorded,
    required this.onTap,
  });

  final TournamentBoard board;
  final bool isRecorded;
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
                // Flexible because the card is a fixed 232 wide and the
                // header now carries three things: the label gives way before
                // the count or the affordance does.
                Flexible(
                  child: Text(
                    t.boardNumber(number: board.boardNumber),
                    style: AppText.captionStrong,
                    overflow: .ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                // Already on the wire and drawn in the chat's board tabs; the
                // card simply never read it.
                if (board.watchers > 0) ...[
                  const Icon(
                    Icons.person_outline,
                    size: 12,
                    color: Palette.inkFaint,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    formatCompactCount(board.watchers),
                    style: AppText.captionStrong.copyWith(
                      color: Palette.inkDim,
                    ),
                  ),
                ],
                const Spacer(),
                if (isRecorded) ...[const _RecPill(), const SizedBox(width: 8)],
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
              BoardWithHands(
                fen: fen,
                board: SizedBox(
                  height: _size,
                  child: IgnorePointer(
                    child: RawBoard(
                      // Seen from white, as the names around it are: the
                      // adapter seats whoever is to move, which turned the
                      // board over every other move.
                      gameState: positionStateFromFen(
                        fen,
                        id: board.gameId,
                      ).copyWith(ownSide: null),
                      isPreview: true,
                    ),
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

/// `recmode on` — the game is being recorded, in the mockup's red dot.
class _RecPill extends StatelessWidget {
  const _RecPill();

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.boards;

    return Tooltip(
      message: t.recTooltip,
      child: Pill(
        background: Palette.redFill16,
        foreground: Palette.red,
        child: Row(
          mainAxisSize: .min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Palette.red,
                shape: .circle,
              ),
            ),
            const SizedBox(width: 4),
            Text(t.rec),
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
        UserAvatar(
          avatarUrl: player.avatarUrl,
          nickname: player.nickname,
          size: 20,
        ),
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

/// Three board-shaped placeholders while the grid loads.
///
/// Plain blocks rather than an animation: the same shape the watch rail uses,
/// and the point is that the section is there, not that something is moving.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: List.generate(
        3,
        (_) => Container(
          width: 232,
          height: 232,
          decoration: BoxDecoration(
            color: Palette.navy3,
            borderRadius: AppRadii.brMd,
          ),
        ),
      ),
    );
  }
}
