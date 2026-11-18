import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_clock.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// Head-to-head: you, the pot, and whoever you are racing.
///
/// The opponent's state comes off the shared STOMP scoreboard, which carries no
/// position — you can see that they have solved it, never what they played.
/// Their rating and title come off the session; a server that sends neither
/// leaves the card as it was, with no badge and no number.
class DuelRail extends StatelessWidget {
  const DuelRail({super.key, required this._session});

  static const opponentProgressKey = ValueKey('duelOpponentProgress');
  static const opponentProgressFillKey = ValueKey('duelOpponentProgressFill');

  final PuzzleSession _session;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.rails.duel;
    final you = _session.you;
    final opponent = _session.players.where((p) => !p.isYou).firstOrNull;
    final opponentRating = opponent?.rating;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        SurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(
                child: _Side(
                  nickname: t.you,
                  avatarUrl: you?.avatarUrl,
                  status: _status(context, you),
                  isYou: true,
                ),
              ),
              Column(
                mainAxisSize: .min,
                children: [
                  Text(
                    t.vs,
                    style: AppText.display.copyWith(
                      fontSize: 18,
                      color: _session.mode.accent,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Pill(child: Text(puzzleAmount(_session.pot))),
                ],
              ),
              Expanded(
                child: _Side(
                  nickname: opponent?.nickname ?? '—',
                  title: opponent?.title,
                  avatarUrl: opponent?.avatarUrl,
                  status: _status(context, opponent),
                  isYou: false,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(t.title, style: AppText.bodyBold),
              const SizedBox(height: 8),
              Text(t.body, style: AppText.bodyDim.copyWith(height: 1.5)),
              const SizedBox(height: 14),
              _OpponentProgress(opponent, accent: _session.mode.accent),
              const SizedBox(height: 8),
              // A Wrap, not a Row: with the rating in front the line outgrows
              // a narrow rail, and the amount drops to the next line instead.
              Wrap(
                crossAxisAlignment: .center,
                runSpacing: 4,
                children: [
                  Text(
                    opponentRating == null
                        ? '${t.winnerTakes} '
                        : '${t.ratedWinnerTakes(rating: opponentRating)} ',
                    style: AppText.caption,
                  ),
                  CoinAmount(
                    amount: puzzleAmount(_session.pot),
                    size: 13,
                    color: Palette.yellow,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              PuzzleClock(
                deadlineAt: _session.deadlineAt,
                serverNow: _session.serverNow,
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _status(BuildContext context, PuzzlePlayer? player) {
    final t = context.t.puzzles.rails.duel;

    if (player == null) return t.solving;

    if (player.solved > 0) return t.solved;

    return player.misses > 0 ? t.out : t.solving;
  }
}

/// How far the opponent has got (`.opp-progress`): full once they have solved
/// it or are out, empty while they are still at it. The scoreboard carries no
/// ply, so there is no honest in-between to draw.
class _OpponentProgress extends StatelessWidget {
  const _OpponentProgress(this._opponent, {required this._accent});

  final PuzzlePlayer? _opponent;
  final Color _accent;

  @override
  Widget build(BuildContext context) {
    final opponent = _opponent;
    final isSolved = opponent != null && opponent.solved > 0;
    final isOut = opponent != null && !isSolved && opponent.misses > 0;

    return ClipRRect(
      key: DuelRail.opponentProgressKey,
      borderRadius: AppRadii.brSm,
      child: Container(
        height: 8,
        color: Palette.navy1,
        alignment: .centerLeft,
        child: FractionallySizedBox(
          key: DuelRail.opponentProgressFillKey,
          widthFactor: isSolved || isOut ? 1 : 0,
          heightFactor: 1,
          child: ColoredBox(color: isOut ? Palette.red : _accent),
        ),
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({
    required this.nickname,
    required this.avatarUrl,
    required this.status,
    required this.isYou,
    this.title,
  });

  final String nickname;
  final String? title;
  final String? avatarUrl;
  final String status;
  final bool isYou;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        UserAvatar(avatarUrl: avatarUrl, nickname: nickname, size: 44),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: .center,
          children: [
            Flexible(
              child: Text(
                nickname,
                style: isYou ? AppText.bodyBold : AppText.body,
                overflow: .ellipsis,
              ),
            ),
            if (title case final title?) ...[
              const SizedBox(width: 6),
              TitleBadge(title),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          status,
          style: AppText.caption.copyWith(
            color: isYou ? Palette.green : Palette.inkDim,
          ),
        ),
      ],
    );
  }
}
