import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_clock.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// Head-to-head: you, the pot, and whoever you are racing.
///
/// The opponent's state comes off the shared STOMP scoreboard, which carries no
/// position — you can see that they have solved it, never what they played.
class DuelRail extends StatelessWidget {
  const DuelRail({super.key, required this._session});

  final PuzzleSession _session;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.rails.duel;
    final you = _session.you;
    final opponent = _session.players.where((p) => !p.isYou).firstOrNull;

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
                      color: Palette.yellow,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Pill(child: Text(puzzleAmount(_session.pot))),
                ],
              ),
              Expanded(
                child: _Side(
                  nickname: opponent?.nickname ?? '—',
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
              Row(
                children: [
                  Text('${t.winnerTakes} ', style: AppText.caption),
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

class _Side extends StatelessWidget {
  const _Side({
    required this.nickname,
    required this.avatarUrl,
    required this.status,
    required this.isYou,
  });

  final String nickname;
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
        Text(
          nickname,
          style: isYou ? AppText.bodyBold : AppText.body,
          overflow: .ellipsis,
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
