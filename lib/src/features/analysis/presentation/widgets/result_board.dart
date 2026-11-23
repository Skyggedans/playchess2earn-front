import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_card.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The result scoreboard — a winner banner (who won and how) over the match
/// score, mirroring the mockup's `ResultBoard`.
class ResultBoard extends StatelessWidget {
  const ResultBoard({super.key, required this.result, this.actions});

  final AnalysisResultInfo result;

  /// A footer under the score, for the caller's own buttons.
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final isDraw = result.outcome == AnalysisOutcome.draw;
    final accent = isDraw ? Palette.inkDim : Palette.yellow;

    return AnalysisCard(
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          // Winner banner — unmistakable who won and how.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isDraw ? Palette.navyPanel : Palette.yellowFill12,
              border: const Border(bottom: BorderSide(color: Palette.line)),
            ),
            child: Row(
              spacing: 12,
              children: [
                Icon(
                  isDraw ? Icons.handshake_outlined : Icons.emoji_events,
                  size: 30,
                  color: accent,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    spacing: 2,
                    children: [
                      Text(result.headline, style: AppText.bodyStrong),
                      Text(result.endingText, style: AppText.captionFaint),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Score — the big centrepiece.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: _ResultPlayer(
                    nickname: result.whiteNickname,
                    player: result.white,
                    isWhite: true,
                    won: result.outcome == AnalysisOutcome.whiteWon,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '${result.whiteScore} : ${result.blackScore}',
                    style: AppText.display.copyWith(
                      fontSize: 30,
                      color: accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Expanded(
                  child: _ResultPlayer(
                    nickname: result.blackNickname,
                    player: result.black,
                    isWhite: false,
                    won: result.outcome == AnalysisOutcome.blackWon,
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ),
          if (actions case final actions?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: actions,
            ),
        ],
      ),
    );
  }
}

/// `rp` — one side of the score: the avatar (crowned for the winner), the
/// nickname with the side's swatch, and the rating with what the game did to
/// it. The black side mirrors the white one, its delta nearer the score.
class _ResultPlayer extends StatelessWidget {
  const _ResultPlayer({
    required this.nickname,
    required this.player,
    required this.isWhite,
    required this.won,
    this.alignEnd = false,
  });

  final String? nickname;
  final AnalysisPlayerInfo? player;
  final bool isWhite;
  final bool won;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final swatch = isWhite ? Palette.pieceWhite : Palette.pieceBlack;
    final delta = player?.ratingDelta;

    final rating = Text(
      player?.rating?.toString() ?? '—',
      style: AppText.captionStrong.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    return Column(
      crossAxisAlignment: alignEnd ? .end : .start,
      spacing: 6,
      children: [
        Stack(
          clipBehavior: .none,
          children: [
            UserAvatar(
              avatarUrl: player?.avatarUrl,
              nickname: nickname,
              size: 44,
            ),
            if (won)
              const Positioned(
                top: -8,
                right: -6,
                child: Icon(
                  Icons.workspace_premium,
                  size: 18,
                  color: Palette.yellow,
                ),
              ),
          ],
        ),
        Row(
          mainAxisSize: .min,
          spacing: 6,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: swatch,
                shape: .circle,
                border: Border.all(color: Palette.line),
              ),
            ),
            Flexible(
              child: Text(
                nickname ?? '—',
                maxLines: 1,
                overflow: .ellipsis,
                textAlign: alignEnd ? .end : .start,
                style: AppText.captionStrong,
              ),
            ),
          ],
        ),
        FittedBox(
          fit: .scaleDown,
          child: Row(
            mainAxisSize: .min,
            spacing: 6,
            children: [
              if (alignEnd && delta != null) _RatingDelta(delta: delta),
              rating,
              if (!alignEnd && delta != null) _RatingDelta(delta: delta),
            ],
          ),
        ),
      ],
    );
  }
}

/// `delta` — ▲ green for a gain, ▼ red for a loss, a muted ±0 for neither.
class _RatingDelta extends StatelessWidget {
  const _RatingDelta({required this._delta});

  final int _delta;

  @override
  Widget build(BuildContext context) {
    final (label, color, fill) = switch (_delta) {
      > 0 => ('▲$_delta', Palette.green, Palette.greenFill16),
      < 0 => ('▼${-_delta}', Palette.redSoft, Palette.redFill16),
      _ => ('±0', Palette.inkDim, Palette.navyPanel),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 3, 6, 2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppText.captionStrong.copyWith(
          fontSize: 11,
          fontWeight: .w900,
          height: 1,
          color: color,
        ),
      ),
    );
  }
}
