import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/board_vote.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// "Who wins?" under a live board (tour2-social.jsx `VoteRow`).
///
/// Asks until the viewer has picked, then shows how the crowd split. The two
/// players at the board may not pick, so they see the split from the start.
/// Nothing at all until the tallies have loaded — and nothing if they cannot
/// be, as from a server older than the votes endpoint: a dead question is
/// worse than none.
class BoardVoteRow extends ConsumerWidget {
  const BoardVoteRow({
    super.key,
    required this._tournamentId,
    required this._board,
    required this._onSignIn,
    this._padding = EdgeInsets.zero,
  });

  final String _tournamentId;
  final TournamentBoard _board;

  /// Around the row when it is shown, so a hidden row leaves no gap behind.
  final EdgeInsets _padding;

  /// Where a guest's pick goes: a vote needs an account to count it against.
  final VoidCallback _onSignIn;

  /// On the split bar's track — what a test measures.
  static const barKey = ValueKey('board-vote-bar');

  /// On one side's share of the bar, present only when it has votes.
  static ValueKey<String> segmentKey(BoardVotePick pick) =>
      ValueKey('board-vote-segment-${pick.name}');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final votes = ref.watch(tournamentBoardVotesProvider(_tournamentId)).value;

    if (votes == null) return const SizedBox.shrink();

    final gameId = _board.gameId;
    final tally = votes[gameId] ?? BoardVoteTally(gameId: gameId);
    final viewerId = ref.watch(currentUserProvider).value?.id;
    final isPlayer =
        viewerId != null &&
        (viewerId == _board.white.userId || viewerId == _board.black.userId);

    final isSignedIn = ref.watch(sessionAccessTokenProvider) != null;

    return Padding(
      padding: _padding,
      child: tally.mine != null || isPlayer
          ? _Split(tally: tally)
          : _Ask(
              total: tally.total,
              onPick: (pick) => isSignedIn
                  ? ref
                        .read(
                          tournamentBoardVotesProvider(_tournamentId).notifier,
                        )
                        .cast(gameId, pick)
                  : _onSignIn(),
            ),
    );
  }
}

String _labelOf(BuildContext context, BoardVotePick pick) {
  final t = context.t.tournaments.boards;

  return switch (pick) {
    .white => t.voteWhite,
    .draw => t.voteDraw,
    .black => t.voteBlack,
  };
}

/// The question, the three picks and how many have answered.
class _Ask extends StatelessWidget {
  const _Ask({required this.total, required this.onPick});

  final int total;
  final ValueChanged<BoardVotePick> onPick;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.boards;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.voteWhoWins.toUpperCase(),
                style: AppText.label.copyWith(color: Palette.inkFaint),
                overflow: .ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(t.voteVotes(count: total), style: AppText.statusLabel),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: BoardVotePick.values
              .map(
                (pick) => Expanded(
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: pick == .white ? 0 : 3,
                      end: pick == .black ? 0 : 3,
                    ),
                    child: _PickButton(
                      label: _labelOf(context, pick),
                      onTap: () => onPick(pick),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _PickButton extends StatelessWidget {
  const _PickButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.navy3,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        side: BorderSide(color: Palette.line),
      ),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text(
            label,
            textAlign: .center,
            maxLines: 1,
            overflow: .ellipsis,
            style: AppText.label.copyWith(fontSize: 12),
          ),
        ),
      ),
    );
  }
}

/// How the crowd split, and the viewer's own pick if they made one.
class _Split extends StatelessWidget {
  const _Split({required this.tally});

  final BoardVoteTally tally;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.boards;
    final mine = tally.mine;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Row(
          children: [
            Text(
              t.voteCrowd(count: tally.total).toUpperCase(),
              style: AppText.label.copyWith(color: Palette.inkFaint),
            ),
            const SizedBox(width: 9),
            Expanded(child: _SplitBar(tally: tally)),
          ],
        ),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(
            text: t.voteLegend(
              white: tally.percentOf(.white),
              draw: tally.percentOf(.draw),
              black: tally.percentOf(.black),
            ),
            children: [
              if (mine != null)
                TextSpan(
                  text: t.voteMine(pick: _labelOf(context, mine)),
                  style: AppText.statusLabel.copyWith(
                    color: Palette.yellow,
                    fontWeight: .w900,
                  ),
                ),
            ],
          ),
          style: AppText.statusLabel.copyWith(color: Palette.inkDim),
        ),
      ],
    );
  }
}

/// The three shares side by side on an 8-px track; with no votes, the track.
class _SplitBar extends StatelessWidget {
  const _SplitBar({required this.tally});

  final BoardVoteTally tally;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: BoardVoteRow.barKey,
      height: 8,
      child: ClipRRect(
        borderRadius: AppRadii.brPill,
        child: ColoredBox(
          color: Palette.navy3,
          // Stretched, or each childless segment is laid out zero high.
          child: Row(
            crossAxisAlignment: .stretch,
            children: BoardVotePick.values
                .where((pick) => tally.countOf(pick) > 0)
                .map(
                  (pick) => Expanded(
                    flex: tally.countOf(pick),
                    child: ColoredBox(
                      key: BoardVoteRow.segmentKey(pick),
                      color: switch (pick) {
                        .white => Palette.pieceWhite,
                        .draw => Palette.voteDraw,
                        .black => Palette.voteBlack,
                      },
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}
