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
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/arena_reactions.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/board_vote_row.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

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
                      tournamentId: _tournamentId,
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
    required this.tournamentId,
    required this.board,
    required this.isRecorded,
    required this.onTap,
  });

  final String tournamentId;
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
                // Flexible because the card is a fixed 232 wide: the label
                // gives way before the REC pill does.
                Flexible(
                  child: Text(
                    t.boardNumber(number: board.boardNumber),
                    style: AppText.captionStrong,
                    overflow: .ellipsis,
                  ),
                ),
                const Spacer(),
                if (isRecorded) const _RecPill(),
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
            // A game that is over has nothing left to react to or to watch
            // live; the poll drops it on its next pass.
            if (!board.isFinished) ...[
              const SizedBox(height: 10),
              // The same reactions as the featured board, on the arena's one
              // topic: the server counts reactions per arena, not per board.
              ArenaReactionBar(
                tournamentId: tournamentId,
                onSignIn: () => const SignInRoute().go(context),
              ),
              const SizedBox(height: 10),
              // The gap under it is its own: the row is nothing until the
              // tallies load, and for good on a server without them.
              BoardVoteRow(
                tournamentId: tournamentId,
                board: board,
                padding: const EdgeInsets.only(bottom: 10),
                onSignIn: () => const SignInRoute().go(context),
              ),
              _WatchCall(watchers: board.watchers, onWatch: onTap),
            ],
          ],
        ),
      ),
    );
  }
}

/// How many are already on the board, and the way onto it.
class _WatchCall extends StatelessWidget {
  const _WatchCall({required this.watchers, required this.onWatch});

  final int watchers;
  final VoidCallback onWatch;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.boards;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        // Nobody yet reads better as nothing than as "0 watching".
        if (watchers > 0) ...[
          Row(
            children: [
              const Icon(
                Icons.person_outline,
                size: 13,
                color: Palette.inkFaint,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  t.watching(count: formatCompactCount(watchers)),
                  style: AppText.captionStrong.copyWith(color: Palette.inkDim),
                  overflow: .ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        GhostButton(
          onPressed: onWatch,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          expand: true,
          child: Row(
            mainAxisSize: .min,
            children: [
              const Icon(Icons.bolt_rounded, size: 14),
              const SizedBox(width: 4),
              Flexible(child: Text(t.watchBoard, overflow: .ellipsis)),
            ],
          ),
        ),
      ],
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
    final title = player.title;
    final reputation = player.reputation;

    // Two lines, because a 232-wide card cannot hold a name, a title, a rank,
    // a rating, a reputation pill and a clock on one: who and how long on the
    // first, what they bring on the second.
    final figures = [
      if (player.rank != null) '#${player.rank}',
      '${player.rating}',
      context.t.tournaments.race.points(points: player.points),
    ].join(' · ');

    return Row(
      children: [
        UserAvatar(
          avatarUrl: player.avatarUrl,
          nickname: player.nickname,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      player.nickname,
                      style: AppText.captionStrong,
                      overflow: .ellipsis,
                    ),
                  ),
                  if (title != null) ...[
                    const SizedBox(width: 6),
                    TitleBadge(title),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  // Only when the server sent one: a dash in every card of an
                  // older server's grid would say nothing nine times.
                  if (reputation != null) ...[
                    ReputationPill(reputation: reputation, isDense: true),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      figures,
                      style: AppText.captionFaint,
                      overflow: .ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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
