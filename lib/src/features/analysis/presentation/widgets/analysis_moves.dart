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
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

/// The engine move list: an engine header + pager, then full-move rows with
/// quality tags and inline "best was…" callouts. Mirrors `AnalysisMoves`.
class AnalysisMoves extends StatelessWidget {
  const AnalysisMoves({
    super.key,
    required this.gameId,
    required this.analysis,
    required this.navigation,
    this.variant,
  });

  final String gameId;
  final GameAnalysis analysis;
  final AnalysisNavigation navigation;

  /// The rules the engine's moves are read by — null reads them off the FEN.
  final GameVariant? variant;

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
                    navigation: navigation,
                    variant: variant,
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
    required this.navigation,
    required this.variant,
  });

  final int number;
  final MoveAnalysis white;
  final MoveAnalysis? black;

  /// The position after each ply, by ply.
  final Map<int, String> fenAfter;
  final AnalysisNavigation navigation;
  final GameVariant? variant;

  @override
  Widget build(BuildContext context) {
    final noted = _noted();

    // Off the game, on an engine line, no move of the game is the one shown.
    final shownPly = navigation.variation == null
        ? navigation.currentPly
        : null;

    final onSeek = navigation.onSeek;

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
                  isSelected: shownPly == white.ply,
                  onTap: () => onSeek(white.ply),
                ),
              ),
              Expanded(
                child: black == null
                    ? const SizedBox.shrink()
                    : _MoveCell(
                        move: black!,
                        isSelected: shownPly == black!.ply,
                        onTap: () => onSeek(black!.ply),
                      ),
              ),
            ],
          ),
        ),
        if (noted != null)
          _MoveNote(
            move: noted,
            fenBefore: fenAfter[noted.ply - 1],
            variant: variant,
            variation: navigation.variation?.ply == noted.ply
                ? navigation.variation
                : null,
            onExplore: navigation.onExplore,
          ),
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

/// The inline note under a flagged move: what it was, what the engine wanted
/// and the line it had in mind. Where the board can show it, the note puts
/// the position before the move on the board with the engine's move drawn,
/// and each move of the line steps the board through it (EG-796).
class _MoveNote extends StatelessWidget {
  const _MoveNote({
    required this.move,
    required this.fenBefore,
    required this.variant,
    required this.variation,
    required this.onExplore,
  });

  final MoveAnalysis move;

  /// The position the move was played from, where the engine's best move and
  /// line were found — null when the analysis did not carry it.
  final String? fenBefore;
  final GameVariant? variant;

  /// The step of this move's line the board shows, or null when it shows
  /// something else.
  final AnalysisVariation? variation;
  final ValueChanged<AnalysisVariation>? onExplore;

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
      (final uci?, final fen?) => sanOf(fen, uci, variant: variant) ?? uci,
      (final uci?, null) => uci,
      (null, _) => null,
    };

    final line = switch ((move.pv, fenBefore)) {
      (final pv?, final fen?) => lineMovesOf(fen, pv, variant: variant),
      _ => const <String>[],
    };

    // The board can show the line only from a position that reads, with a
    // best move the rules there allow.
    final explore = onExplore;
    final bestMove = move.bestMove ?? move.pv?.firstOrNull;

    final canExplore = switch ((explore, fenBefore, bestMove)) {
      (_?, final fen?, final uci?) =>
        variationBoardOf(
              fenBefore: fen,
              line: [uci],
              step: 0,
              variant: variant,
            )?.shown !=
            null,
      _ => false,
    };

    final headline = RichText(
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
    );

    void show(int step) =>
        explore?.call(AnalysisVariation(ply: move.ply, step: step));

    return Container(
      margin: const EdgeInsets.fromLTRB(34, 2, 8, 6),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: variation?.step == 0 ? 0.22 : 0.1),
        borderRadius: AppRadii.brSm,
        border: Border(left: BorderSide(color: color, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 1,
        children: [
          if (canExplore && best != null)
            Semantics(
              key: ValueKey('analysis-best-move-${move.ply}'),
              button: true,
              selected: variation?.step == 0,
              label: l10n.showBestMove(move: best),
              excludeSemantics: true,
              onTap: () => show(0),
              child: Tooltip(
                message: l10n.showBestMove(move: best),
                excludeFromSemantics: true,
                child: InkWell(
                  borderRadius: AppRadii.brSm,
                  mouseCursor: SystemMouseCursors.click,
                  onTap: () => show(0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    child: headline,
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: headline,
            ),
          if (line.isNotEmpty)
            Wrap(
              key: const ValueKey('analysis-best-line'),
              spacing: 2,
              runSpacing: 2,
              children: [
                for (final (index, label) in line.indexed)
                  _LineMove(
                    label: label,
                    isSelected: variation?.step == index + 1,
                    onTap: canExplore ? () => show(index + 1) : null,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// One move of the engine's line — a button that puts the position after it
/// on the board, or plain text where the board cannot.
class _LineMove extends StatelessWidget {
  const _LineMove({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Text(
        label,
        style: context.appText.algebraic.copyWith(
          fontSize: 11.5,
          fontWeight: isSelected ? .w700 : null,
          color: isSelected ? Palette.onPrimary : Palette.inkFaint,
        ),
      ),
    );

    if (onTap == null) return text;

    return Semantics(
      button: true,
      selected: isSelected,
      label: context.t.analysis.showLineMove(move: label),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: AppRadii.brSm,
        mouseCursor: SystemMouseCursors.click,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isSelected ? Palette.yellow : Colors.transparent,
            borderRadius: AppRadii.brSm,
          ),
          child: text,
        ),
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
    final l10n = context.t.analysis;

    // The theme draws the thumb (navy when on) apart from the gold track, so
    // the on state reads as a switch rather than a gold pill (EG-805).
    return Tooltip(
      message: isShown ? l10n.engineSwitchOn : l10n.engineSwitchOff,
      excludeFromSemantics: true,
      child: Semantics(
        label: l10n.engineSwitch,
        child: Switch(
          value: isShown,
          onChanged: (_) =>
              ref.read(engineShownProvider(gameId).notifier).toggle(),
          materialTapTargetSize: .shrinkWrap,
        ),
      ),
    );
  }
}
