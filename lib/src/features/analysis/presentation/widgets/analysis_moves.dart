import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/engine_line.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_card.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_format.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/nav_bar.dart';

/// The engine move list: an engine header + pager, then full-move rows with
/// quality tags and inline "best was…" callouts. Mirrors `AnalysisMoves`.
class AnalysisMoves extends StatelessWidget {
  const AnalysisMoves({
    super.key,
    required this.gameId,
    required this.analysis,
    required this.navigation,
  });

  final String gameId;
  final GameAnalysis analysis;
  final AnalysisNavigation navigation;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis;
    final moves = analysis.moves;

    // Pair plies into full-move rows: white = 2r, black = 2r + 1.
    final rowCount = (moves.length + 1) ~/ 2;

    // The engine's moves are found in the position before a ply, which is the
    // position after the one before it.
    final fenAfter = {
      for (final move in moves)
        if (move.fen != null) move.ply: move.fen!,
    };

    return AnalysisCard(
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Palette.line)),
            ),
            child: Row(
              mainAxisAlignment: .spaceBetween,
              children: [
                Flexible(
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Text(
                        analysis.depth != null
                            ? '${l10n.engineTitle} · ${l10n.engineDepth(depth: analysis.depth!)}'
                            : l10n.engineTitle,
                        style: AppText.captionStrong,
                        overflow: .ellipsis,
                      ),
                      if (analysis.engine != null)
                        Text(
                          analysis.engine!,
                          style: AppText.captionFaint,
                          overflow: .ellipsis,
                        ),
                    ],
                  ),
                ),
                _EngineSwitch(gameId: gameId),
                AnalysisNavBar(
                  onFirst: navigation.onFirst,
                  onPrevious: navigation.onPrevious,
                  onNext: navigation.onNext,
                  onLast: navigation.onLast,
                ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: .stretch,
                children: List.generate(
                  rowCount,
                  (row) => _MoveRow(
                    number: row + 1,
                    white: moves[row * 2],
                    black: row * 2 + 1 < moves.length
                        ? moves[row * 2 + 1]
                        : null,
                    fenAfter: fenAfter,
                    currentPly: navigation.currentPly,
                    onSeek: navigation.onSeek,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoveRow extends StatelessWidget {
  const _MoveRow({
    required this.number,
    required this.white,
    required this.black,
    required this.fenAfter,
    required this.currentPly,
    required this.onSeek,
  });

  final int number;
  final MoveAnalysis white;
  final MoveAnalysis? black;

  /// The position after each ply, by ply.
  final Map<int, String> fenAfter;
  final int? currentPly;
  final ValueChanged<int> onSeek;

  @override
  Widget build(BuildContext context) {
    final noted = _noted();

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        ColoredBox(
          color: number.isEven
              ? Palette.ink.withValues(alpha: 0.02)
              : Colors.transparent,
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Text(
                  '$number.',
                  textAlign: .center,
                  style: AppText.statusLabel.copyWith(fontSize: 12.5),
                ),
              ),
              Expanded(
                child: _MoveCell(
                  move: white,
                  isSelected: currentPly == white.ply,
                  onTap: () => onSeek(white.ply),
                ),
              ),
              Expanded(
                child: black == null
                    ? const SizedBox.shrink()
                    : _MoveCell(
                        move: black!,
                        isSelected: currentPly == black!.ply,
                        onTap: () => onSeek(black!.ply),
                      ),
              ),
            ],
          ),
        ),
        if (noted != null)
          _MoveNote(move: noted, fenBefore: fenAfter[noted.ply - 1]),
      ],
    );
  }

  /// The worst-tagged move in the row earns the inline note.
  MoveAnalysis? _noted() {
    final candidates =
        [white, black]
            .whereType<MoveAnalysis>()
            .where((move) => move.quality != null)
            .toList()
          ..sort((a, b) => b.quality!.index.compareTo(a.quality!.index));

    return candidates.isEmpty ? null : candidates.first;
  }
}

class _MoveCell extends StatelessWidget {
  const _MoveCell({
    required this.move,
    required this.isSelected,
    required this.onTap,
  });

  final MoveAnalysis move;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final quality = move.quality;
    final color = quality == null ? null : qualityColor(quality);

    return InkWell(
      borderRadius: AppRadii.brSm,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellow : Colors.transparent,
          borderRadius: AppRadii.brSm,
        ),
        child: Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Flexible(
              child: Row(
                mainAxisSize: .min,
                children: [
                  Flexible(
                    child: Text(
                      move.san ?? move.uci ?? '',
                      overflow: .ellipsis,
                      style: context.appText.algebraic.copyWith(
                        fontSize: 12.5,
                        fontWeight: .w700,
                        color: isSelected ? Palette.onPrimary : Palette.ink,
                      ),
                    ),
                  ),
                  if (quality != null)
                    Text(
                      qualityTag(quality),
                      style: AppText.captionStrong.copyWith(
                        fontSize: 11,
                        color: isSelected ? Palette.onPrimary : color,
                      ),
                    ),
                ],
              ),
            ),
            Text(
              formatEvaluation(cp: move.cp, mate: move.mate),
              style: AppText.captionFaint.copyWith(
                fontSize: 11,
                color: isSelected
                    ? Palette.onPrimary.withValues(alpha: 0.7)
                    : Palette.inkFaint,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoveNote extends StatelessWidget {
  const _MoveNote({required this.move, required this.fenBefore});

  final MoveAnalysis move;

  /// The position the move was played from, where the engine's best move and
  /// line were found — null when the analysis did not carry it.
  final String? fenBefore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis;
    final quality = move.quality!;
    final color = qualityColor(quality);

    final word = switch (quality) {
      MoveQuality.inaccuracy => l10n.quality.inaccuracy,
      MoveQuality.mistake => l10n.quality.mistake,
      MoveQuality.blunder => l10n.quality.blunder,
    };

    // SAN where the position reads; the raw UCI is still better than nothing.
    final best = switch ((move.bestMove, fenBefore)) {
      (final uci?, final fen?) => sanOf(fen, uci) ?? uci,
      (final uci?, null) => uci,
      (null, _) => null,
    };

    final line = switch ((move.pv, fenBefore)) {
      (final pv?, final fen?) => numberedLineOf(fen, pv),
      _ => null,
    };

    return Container(
      margin: const EdgeInsets.fromLTRB(34, 2, 8, 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: AppRadii.brSm,
        border: Border(left: BorderSide(color: color, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: .start,
        spacing: 3,
        children: [
          RichText(
            text: TextSpan(
              style: AppText.captionFaint,
              children: [
                TextSpan(
                  text: '$word. ',
                  style: AppText.captionStrong.copyWith(color: color),
                ),
                if (best != null) TextSpan(text: l10n.bestWas(move: best)),
              ],
            ),
          ),
          if (line != null)
            Text(
              line,
              key: const ValueKey('analysis-best-line'),
              style: context.appText.algebraic.copyWith(
                fontSize: 11.5,
                color: Palette.inkFaint,
              ),
            ),
        ],
      ),
    );
  }
}

/// The on/off the mockup puts in the engine panel's header.
///
/// It governs the evaluation bar beside the board, not the annotations below —
/// those are what the panel is for. Reading a position without a number arguing
/// with you is a thing players want; reading it without the mistakes named is
/// not.
class _EngineSwitch extends ConsumerWidget {
  const _EngineSwitch({required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isShown = ref.watch(engineShownProvider(gameId));

    return Tooltip(
      message: context.t.analysis.engineToggle,
      child: Switch(
        value: isShown,
        onChanged: (_) =>
            ref.read(engineShownProvider(gameId).notifier).toggle(),
        materialTapTargetSize: .shrinkWrap,
      ),
    );
  }
}
