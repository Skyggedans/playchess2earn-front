import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_clock.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The race's side panel: the clock beside the viewer's place, then every
/// player at the table on one shared lane, advancing as they score.
///
/// The lanes are ranked the way the server settles — score, then solves — and
/// every number on them is the scoreboard's, so a broadcast moves the markers
/// and nothing else does.
class RaceRail extends StatelessWidget {
  const RaceRail({super.key, required this._session});

  final PuzzleSession _session;

  /// The mockup's race line, in points.
  ///
  /// The server sets no points goal — a race ends on the clock — so this is
  /// the scale the lanes are drawn against, and it stretches to the leader once
  /// someone passes it rather than piling the whole field at the far end.
  static const _raceLine = 20;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.rails.race;
    final standings = _session.standings;
    final yourPlace = standings.indexWhere((p) => p.isYou) + 1;
    final leaderScore = standings.firstOrNull?.score ?? 0;
    final line = math.max(_raceLine, leaderScore);
    final accent = _session.mode.accent;
    final split = _session.splitBps;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        SurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: PuzzleClock(
                  deadlineAt: _session.deadlineAt,
                  serverNow: _session.serverNow,
                ),
              ),
              if (yourPlace > 0)
                _PlaceChip(
                  label: t.place(place: yourPlace),
                  color: accent,
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              Text(t.title(count: line), style: AppText.actionStrong),
              const SizedBox(height: 10),
              for (final (index, player) in standings.indexed) ...[
                if (index > 0) const SizedBox(height: 9),
                _Lane(
                  key: ValueKey(player.nickname),
                  player: player,
                  line: line,
                ),
              ],
              const SizedBox(height: 10),
              Text(
                split == null || split.isEmpty
                    ? t.splits
                    : _splitLine(context, split),
                style: AppText.captionFaint.copyWith(color: Palette.inkDim),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The server's split, every paid place named: `Podium splits the pot — 1st
  /// 50% · 2nd 30% · 3rd 20%`. Only a server that predates EG-766 leaves the
  /// mockup's line in its place.
  String _splitLine(BuildContext context, List<int> split) {
    final t = context.t.puzzles.rails.race;
    final shares = split.indexed
        .where((entry) => entry.$2 > 0)
        .map((entry) => t.share(n: entry.$1 + 1, share: puzzleShare(entry.$2)))
        .join(t.shareSeparator);

    return t.splitsOf(shares: shares);
  }
}

/// The viewer's place in the field, outlined in the race's accent: `P2`.
class _PlaceChip extends StatelessWidget {
  const _PlaceChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const ValueKey('race-place'),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 2),
        borderRadius: const BorderRadius.all(Radius.circular(9)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Text(label, style: AppText.actionStrong.copyWith(color: color)),
      ),
    );
  }
}

/// One player's lane: their name, the track with their marker on it, and
/// their points.
class _Lane extends StatelessWidget {
  const _Lane({super.key, required this.player, required this.line});

  final PuzzlePlayer player;

  /// The score drawn at the far end of the track.
  final int line;

  /// How far along the track a marker may go: the mockup's `min(94, …)%`, which
  /// keeps the glyph inside the track at the line.
  static const _reach = 0.94;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.rails;
    final nickname = player.nickname;
    final progress = math.min(_reach, player.score / line * _reach);

    return Row(
      children: [
        SizedBox(
          width: 64,
          child: Text(
            player.isYou ? t.duel.you : nickname,
            key: ValueKey('race-name-$nickname'),
            maxLines: 1,
            softWrap: false,
            overflow: .ellipsis,
            style: player.isYou
                ? AppText.statusLabel.copyWith(
                    color: Palette.yellow,
                    fontWeight: .w800,
                  )
                : AppText.statusLabel.copyWith(
                    color: Palette.inkDim,
                    fontWeight: .w400,
                  ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _Track(
            nickname: nickname,
            progress: progress,
            isYou: player.isYou,
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 28,
          child: Text(
            '${player.score}',
            key: ValueKey('race-points-$nickname'),
            textAlign: .right,
            maxLines: 1,
            softWrap: false,
            style: AppText.captionStrong,
          ),
        ),
      ],
    );
  }
}

/// The track itself, with the player's marker [progress] of the way along it:
/// a gold knight for the viewer, a pawn for everyone else.
class _Track extends StatelessWidget {
  const _Track({
    required this.nickname,
    required this.progress,
    required this.isYou,
  });

  final String nickname;
  final double progress;
  final bool isYou;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: ValueKey('race-track-$nickname'),
      height: 22,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(6)),
        child: ColoredBox(
          color: Palette.navy4,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.ease,
                  left: progress * constraints.maxWidth,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    key: ValueKey('race-racer-$nickname'),
                    child: PieceMark(
                      role: isYou ? .knight : .pawn,
                      size: 18,
                      color: isYou ? Palette.yellow : Palette.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
