import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';

/// A board counts as won / lost rather than drawn once its score is this far
/// from the half point. The server sends exactly 1, 0.5 or 0; the tolerance is
/// only so a float never reads a win as a draw.
const double _decisive = 0.25;

/// Wraps the info-bar score chip with the head-to-head record: every board the
/// two players have finished against each other, newest first.
///
/// Open during play as well as after it — the record is about their past
/// meetings, so waiting for this game to end would hide it exactly when it is
/// most interesting. When the finished match holds more than one board, the
/// panel also keeps the round picker that re-points the analysis, which is the
/// only way to reach an earlier board of the same match.
class HeadToHeadAnchor extends ConsumerWidget {
  const HeadToHeadAnchor({
    super.key,
    required this.gameId,
    required this.gameState,
    required this.isFinished,
    required this.child,
  });

  final String gameId;
  final GameState gameState;
  final bool isFinished;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lobby = gameState.lobbyGame;

    // A seat is still empty, so there is no pairing to look up.
    if (lobby?.whitePlayer == null || lobby?.blackPlayer == null) {
      return child;
    }

    return MenuAnchor(
      style: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(Palette.navy2),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: AppRadii.brMd,
            side: const BorderSide(color: Palette.lineStrong),
          ),
        ),
      ),
      builder: (context, controller, _) => InkWell(
        borderRadius: AppRadii.brSm,
        onTap: () => controller.isOpen ? controller.close() : controller.open(),
        child: Row(
          mainAxisSize: .min,
          spacing: 3,
          children: [
            child,
            const Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: Palette.inkDim,
            ),
          ],
        ),
      ),
      menuChildren: [
        _Panel(gameId: gameId, gameState: gameState, isFinished: isFinished),
      ],
    );
  }
}

class _Panel extends ConsumerWidget {
  const _Panel({
    required this.gameId,
    required this.gameState,
    required this.isFinished,
  });

  final String gameId;
  final GameState gameState;
  final bool isFinished;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.h2h;
    final record = ref.watch(headToHeadProvider(gameId));

    // The round picker is an analysis affordance: there is nothing to re-point
    // while the game is still being played.
    final rounds = isFinished
        ? ref.watch(gameRoundsProvider(gameId)).value ?? const <GameRound>[]
        : const <GameRound>[];

    final hasMatchSection = rounds.length > 1;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 380, minWidth: 320),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          _Header(gameState: gameState, record: record.value),
          Flexible(
            // Not `primary`: the menu overlay already owns the context's
            // PrimaryScrollController, and a second position on it makes the
            // menu's own scrollbar assert.
            child: SingleChildScrollView(
              primary: false,
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  if (hasMatchSection) ...[
                    _SectionLabel(label: l10n.thisMatch),
                    _MatchRounds(
                      gameId: gameId,
                      gameState: gameState,
                      rounds: rounds,
                    ),
                    _SectionLabel(label: l10n.title),
                  ],
                  record.when(
                    data: (data) => _Boards(rounds: data.rounds),
                    error: (_, _) => _Note(text: l10n.empty),
                    loading: () => const _Loading(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Both names and the running score across every meeting. The leader's half is
/// green and the trailing half red — the number is a standing, not a statistic.
class _Header extends StatelessWidget {
  const _Header({required this.gameState, required this.record});

  final GameState gameState;
  final HeadToHead? record;

  @override
  Widget build(BuildContext context) {
    final whiteScore = record?.whiteScore;
    final blackScore = record?.blackScore;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              gameState.whitePlayerNickname ?? '—',
              overflow: .ellipsis,
              style: AppText.captionStrong,
            ),
          ),
          Row(
            mainAxisSize: .min,
            spacing: 4,
            children: [
              _ScoreHalf(score: whiteScore, other: blackScore),
              Text(
                '–',
                style: AppText.bodyStrong.copyWith(color: Palette.inkDim),
              ),
              _ScoreHalf(score: blackScore, other: whiteScore),
            ],
          ),
          Expanded(
            child: Text(
              gameState.blackPlayerNickname ?? '—',
              overflow: .ellipsis,
              textAlign: .end,
              style: AppText.captionStrong,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreHalf extends StatelessWidget {
  const _ScoreHalf({required this.score, required this.other});

  final double? score;
  final double? other;

  @override
  Widget build(BuildContext context) {
    final color = score == null || other == null || score == other
        ? Palette.ink
        : score! > other!
        ? Palette.green
        : Palette.red;

    return Text(
      score == null ? '—' : _formatScore(score!),
      style: AppText.bodyStrong.copyWith(
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Half points make the score fractional, but a whole one should not read
/// "12.0".
String _formatScore(double score) => score == score.roundToDouble()
    ? score.toStringAsFixed(0)
    : score.toStringAsFixed(1);

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      child: Text(
        label.toUpperCase(),
        style: AppText.label.copyWith(fontSize: 9.5, color: Palette.inkDim),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(18),
      child: Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      child: Text(
        text,
        textAlign: .center,
        style: AppText.caption.copyWith(color: Palette.inkDim),
      ),
    );
  }
}

class _Boards extends StatelessWidget {
  const _Boards({required this.rounds});

  final List<HeadToHeadRound> rounds;

  @override
  Widget build(BuildContext context) {
    if (rounds.isEmpty) {
      return _Note(text: context.t.game.h2h.empty);
    }

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: rounds.indexed
          .map((entry) => _BoardRow(round: entry.$2, isStriped: entry.$1.isOdd))
          .toList(),
    );
  }
}

class _BoardRow extends StatelessWidget {
  const _BoardRow({required this.round, required this.isStriped});

  final HeadToHeadRound round;
  final bool isStriped;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: isStriped ? Palette.rowStripe : Colors.transparent,
      child: Row(
        children: [
          Expanded(
            child: _PlayerCell(
              rating: round.whiteRatingAfter,
              delta: round.whiteRatingDelta,
              isAlignedEnd: false,
            ),
          ),
          _ResultCell(score: round.whiteScore),
          const SizedBox(
            width: 24,
            child: Icon(Icons.circle, size: 5, color: Palette.inkFaint),
          ),
          _ResultCell(score: 1 - round.whiteScore),
          Expanded(
            child: _PlayerCell(
              rating: round.blackRatingAfter,
              delta: round.blackRatingDelta,
              isAlignedEnd: true,
            ),
          ),
        ],
      ),
    );
  }
}

/// What that board left the player rated, and what it cost or paid.
///
/// Both are blank for a casual board and for one played before the server began
/// recording them — there is nothing honest to put there, and a made-up number
/// in a rating column is worse than a dash.
class _PlayerCell extends StatelessWidget {
  const _PlayerCell({
    required this.rating,
    required this.delta,
    required this.isAlignedEnd,
  });

  final int? rating;
  final int? delta;
  final bool isAlignedEnd;

  @override
  Widget build(BuildContext context) {
    final ratingText = Text(
      '${rating ?? '—'}',
      style: AppText.caption.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    return Row(
      mainAxisAlignment: isAlignedEnd ? .end : .start,
      mainAxisSize: .min,
      spacing: 5,
      children: [
        if (isAlignedEnd) ...[
          if (delta != null) _Delta(delta: delta!),
          ratingText,
        ] else ...[
          ratingText,
          if (delta != null) _Delta(delta: delta!),
        ],
      ],
    );
  }
}

class _Delta extends StatelessWidget {
  const _Delta({required this.delta});

  final int delta;

  @override
  Widget build(BuildContext context) {
    return Text(
      delta >= 0 ? '+$delta' : '$delta',
      style: AppText.label.copyWith(
        fontSize: 9.5,
        color: delta >= 0 ? Palette.green : Palette.red,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class _ResultCell extends StatelessWidget {
  const _ResultCell({required this.score});

  final double score;

  @override
  Widget build(BuildContext context) {
    final isWin = score > 1 - _decisive;
    final isLoss = score < _decisive;

    final color = isWin
        ? Palette.green
        : isLoss
        ? Palette.red
        : Palette.inkDim;

    return SizedBox(
      width: 30,
      child: Text(
        isWin
            ? '1'
            : isLoss
            ? '0'
            : '½',
        textAlign: .center,
        style: AppText.bodyStrong.copyWith(color: color),
      ),
    );
  }
}

/// The rounds of the finished match, kept because selecting one is the only way
/// to point the analysis at an earlier board.
class _MatchRounds extends ConsumerWidget {
  const _MatchRounds({
    required this.gameId,
    required this.gameState,
    required this.rounds,
  });

  final String gameId;
  final GameState gameState;
  final List<GameRound> rounds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cursor = ref.watch(analysisCursorProvider(gameId));
    final selectedRound = cursor.round ?? gameState.currentRoundNumber;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: rounds
          .map(
            (round) => _MatchRoundRow(
              round: round,
              isSelected: round.number == selectedRound,
              onTap: () {
                ref
                    .read(analysisCursorProvider(gameId).notifier)
                    .selectRound(round.number);
                MenuController.maybeOf(context)?.close();
              },
            ),
          )
          .toList(),
    );
  }
}

class _MatchRoundRow extends StatelessWidget {
  const _MatchRoundRow({
    required this.round,
    required this.isSelected,
    required this.onTap,
  });

  final GameRound round;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final whiteScore = switch (round.winnerSide) {
      .white => 1.0,
      .black => 0.0,
      null => 0.5,
    };

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        color: isSelected ? Palette.yellowFill12 : Colors.transparent,
        child: Row(
          children: [
            Expanded(
              child: Text(
                '#${round.number}',
                style: AppText.caption.copyWith(color: Palette.inkDim),
              ),
            ),
            _ResultCell(score: whiteScore),
            const SizedBox(
              width: 24,
              child: Icon(Icons.circle, size: 5, color: Palette.inkFaint),
            ),
            _ResultCell(score: 1 - whiteScore),
            const Expanded(child: SizedBox.shrink()),
          ],
        ),
      ),
    );
  }
}
