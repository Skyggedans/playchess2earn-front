import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_card.dart';

/// The result scoreboard — a winner banner (who won and how) over the match
/// score, mirroring the mockup's `ResultBoard`.
class ResultBoard extends StatelessWidget {
  const ResultBoard({super.key, required this.result});

  final AnalysisResultInfo result;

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
                    isWhite: false,
                    won: result.outcome == AnalysisOutcome.blackWon,
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultPlayer extends StatelessWidget {
  const _ResultPlayer({
    required this.nickname,
    required this.isWhite,
    required this.won,
    this.alignEnd = false,
  });

  final String? nickname;
  final bool isWhite;
  final bool won;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final swatch = isWhite ? Palette.pieceWhite : Palette.pieceBlack;

    return Column(
      crossAxisAlignment: alignEnd ? .end : .start,
      spacing: 6,
      children: [
        Row(
          mainAxisSize: .min,
          spacing: 6,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: swatch,
                shape: .circle,
                border: Border.all(color: Palette.line),
              ),
            ),
            if (won)
              const Icon(
                Icons.workspace_premium,
                size: 16,
                color: Palette.yellow,
              ),
          ],
        ),
        Text(
          nickname ?? '—',
          maxLines: 1,
          overflow: .ellipsis,
          textAlign: alignEnd ? .end : .start,
          style: AppText.captionStrong,
        ),
      ],
    );
  }
}
