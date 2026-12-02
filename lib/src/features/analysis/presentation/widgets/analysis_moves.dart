import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/engine_line.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/mistake_drills.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_card.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_format.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/coach_thread.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/learn_from_mistakes_footer.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/nav_bar.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/review_summary.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

/// The game's review (EG-806): the engine header and pager, then the
/// summary row with the AI recap, then full-move rows with quality tags and
/// inline "best was…" callouts. Every move can be talked over with the coach
/// in a thread that opens right under it, one thread open at a time.
class AnalysisMoves extends HookWidget {
  const AnalysisMoves({
    super.key,
    required this.gameId,
    required this.round,
    required this.analysis,
    required this.navigation,
    this.variant,
    this.viewerSide,
    this.onSignIn,
    this.onUnlock,
    this.maxListHeight = defaultMaxListHeight,
  });

  /// How tall the list grows beside a board that stays in view before it
  /// scrolls on its own.
  static const defaultMaxListHeight = 520.0;

  final String gameId;
  final int round;
  final GameAnalysis analysis;
  final AnalysisNavigation navigation;

  /// The rules the engine's moves are read by — null reads them off the FEN.
  final GameVariant? variant;

  /// The side the viewer played — null for a spectator, who is offered no
  /// mistakes to learn from, having made none.
  final MoveSide? viewerSide;

  /// Takes a signed-out viewer to sign in, to ask the coach.
  final VoidCallback? onSignIn;

  /// Opens more questions once none are left — null while there is no way
  /// to get them.
  final VoidCallback? onUnlock;

  /// The most the list takes before it scrolls inside itself — null lets it
  /// run its full length, for a page that scrolls it instead.
  final double? maxListHeight;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis;
    final moves = analysis.moves;

    // The open thread: a ply, [_gameThread] for the whole game, or none.
    final openThread = useState<int?>(null);

    // Pair plies into full-move rows: white = 2r, black = 2r + 1.
    final rowCount = (moves.length + 1) ~/ 2;

    // The engine's moves are found in the position before a ply, which is the
    // position after the one before it.
    final fenAfter = {
      for (final move in moves)
        if (move.fen != null) move.ply: move.fen!,
    };

    // Asking about a move takes the board to it; asked again, the thread
    // folds away.
    void ask(int ply) {
      if (openThread.value == ply) {
        openThread.value = null;

        return;
      }

      navigation.onSeek(ply);
      openThread.value = ply;
    }

    final rows = Column(
      crossAxisAlignment: .stretch,
      children: [
        ReviewSummary(
          gameId: gameId,
          round: round,
          moves: moves,
          onSeek: navigation.onSeek,
          isThreadOpen: openThread.value == _gameThread,
          onToggleThread: () => openThread.value =
              openThread.value == _gameThread ? null : _gameThread,
          onSignIn: onSignIn,
          onUnlock: onUnlock,
        ),
        const SizedBox(height: 4),
        ...List.generate(
          rowCount,
          (row) => _MoveRow(
            number: row + 1,
            white: moves[row * 2],
            black: row * 2 + 1 < moves.length ? moves[row * 2 + 1] : null,
            fenAfter: fenAfter,
            navigation: navigation,
            variant: variant,
            openThread: openThread.value,
            onAsk: ask,
            thread: _ThreadInputs(
              gameId: gameId,
              round: round,
              moves: moves,
              onSeek: navigation.onSeek,
              onSignIn: onSignIn,
              onUnlock: onUnlock,
            ),
          ),
        ),
        const SizedBox(height: 4),
      ],
    );

    final listHeight = maxListHeight;
    final drills = _drillsOf(viewerSide);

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
          if (listHeight == null)
            rows
          else
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: listHeight),
              child: SingleChildScrollView(child: rows),
            ),
          if (drills.isNotEmpty) LearnFromMistakesFooter(drills: drills),
        ],
      ),
    );
  }

  /// The viewer's bad moves to learn from — only on the standard board, the
  /// one the drills' board plays by.
  List<MistakeDrill> _drillsOf(MoveSide? side) {
    final isStandard = variant == null || variant == .classic;

    return side == null || !isStandard
        ? const []
        : mistakeDrillsOf(analysis.moves, side);
  }
}

/// [AnalysisMoves]' open-thread value for the thread about the whole game —
/// never a ply, which counts from 1.
const _gameThread = 0;

/// What a move's thread needs beyond the move, handed down the rows.
@immutable
class _ThreadInputs {
  const _ThreadInputs({
    required this.gameId,
    required this.round,
    required this.moves,
    required this.onSeek,
    required this.onSignIn,
    required this.onUnlock,
  });

  final String gameId;
  final int round;
  final List<MoveAnalysis> moves;

  /// Takes the board to a move the coach names.
  final ValueChanged<int> onSeek;
  final VoidCallback? onSignIn;
  final VoidCallback? onUnlock;
}

class _MoveRow extends HookWidget {
  const _MoveRow({
    required this.number,
    required this.white,
    required this.black,
    required this.fenAfter,
    required this.navigation,
    required this.variant,
    required this.openThread,
    required this.onAsk,
    required this.thread,
  });

  final int number;
  final MoveAnalysis white;
  final MoveAnalysis? black;

  /// The position after each ply, by ply.
  final Map<int, String> fenAfter;
  final AnalysisNavigation navigation;
  final GameVariant? variant;

  /// The ply whose thread is open, if any.
  final int? openThread;
  final ValueChanged<int> onAsk;
  final _ThreadInputs thread;

  @override
  Widget build(BuildContext context) {
    // Called unconditionally: a mouse can arrive or leave at any time.
    final hasHover = useHasHover();
    final noted = _noted();

    // Off the game, on an engine line, no move of the game is the one shown.
    final shownPly = navigation.variation == null
        ? navigation.currentPly
        : null;

    final onSeek = navigation.onSeek;
    final played = [white, black].whereType<MoveAnalysis>();
    final threadMove = played.where((m) => m.ply == openThread).firstOrNull;

    // On a touch screen there is no hover to reveal Ask coach with: the move
    // on the board offers it under its row, unless its note already does.
    final offered = hasHover
        ? null
        : played
              .where(
                (move) =>
                    move.ply == shownPly &&
                    move.quality == null &&
                    move.ply != openThread,
              )
              .firstOrNull;

    // A second tap on the move on the board opens its thread.
    void tap(MoveAnalysis move) =>
        move.ply == shownPly ? onAsk(move.ply) : onSeek(move.ply);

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
                  onTap: () => tap(white),
                  onAsk: white.quality == null ? () => onAsk(white.ply) : null,
                ),
              ),
              Expanded(
                child: switch (black) {
                  final black? => _MoveCell(
                    move: black,
                    isSelected: shownPly == black.ply,
                    onTap: () => tap(black),
                    onAsk: black.quality == null
                        ? () => onAsk(black.ply)
                        : null,
                  ),
                  null => const SizedBox.shrink(),
                },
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
            isThreadOpen: openThread == noted.ply,
            onAsk: () => onAsk(noted.ply),
          ),
        if (offered != null)
          _AskMovePill(move: offered, onTap: () => onAsk(offered.ply)),
        if (threadMove != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(34, 2, 8, 8),
            child: _MoveThread(move: threadMove, inputs: thread),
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

/// The thread about one move, with the questions a move raises.
class _MoveThread extends StatelessWidget {
  const _MoveThread({required this.move, required this.inputs});

  final MoveAnalysis move;
  final _ThreadInputs inputs;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis.coach;

    return CoachThread(
      key: ValueKey('coach-thread-${move.ply}'),
      gameId: inputs.gameId,
      round: inputs.round,
      ply: move.ply,
      moves: inputs.moves,
      onSeek: inputs.onSeek,
      prompts: [
        if (move.quality != null) l10n.movePrompts.whyMistake,
        l10n.movePrompts.bestInstead,
        l10n.movePrompts.idea,
      ],
      hint: l10n.moveInputHint(move: moveLabel(move)),
      onSignIn: inputs.onSignIn,
      onUnlock: inputs.onUnlock,
    );
  }
}

/// The touch screen's Ask coach for the move on the board.
class _AskMovePill extends StatelessWidget {
  const _AskMovePill({required this.move, required this.onTap});

  final MoveAnalysis move;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(34, 0, 8, 4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: _AskCoachButton(
          ply: move.ply,
          label: context.t.analysis.coach.askMoveAbout(move: moveLabel(move)),
          onTap: onTap,
        ),
      ),
    );
  }
}

/// Ask coach, as a small text button.
class _AskCoachButton extends StatelessWidget {
  const _AskCoachButton({
    required this.ply,
    required this.label,
    required this.onTap,
    this.isOpen = false,
  });

  final int ply;
  final String label;
  final VoidCallback onTap;
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      key: E2eKeys.coachAsk(ply),
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: Palette.yellow,
        visualDensity: .compact,
        minimumSize: const Size(0, 28),
        tapTargetSize: .shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 6),
      ),
      icon: Icon(isOpen ? Icons.expand_less : Icons.forum_outlined, size: 14),
      label: Text(
        label,
        overflow: .ellipsis,
        style: AppText.captionStrong.copyWith(
          fontSize: 11.5,
          color: Palette.yellow,
        ),
      ),
    );
  }
}

class _MoveCell extends HookWidget {
  const _MoveCell({
    required this.move,
    required this.isSelected,
    required this.onTap,
    required this.onAsk,
  });

  final MoveAnalysis move;
  final bool isSelected;
  final VoidCallback onTap;

  /// Opens the move's thread — null where its note offers that instead.
  final VoidCallback? onAsk;

  @override
  Widget build(BuildContext context) {
    // Called unconditionally — touch never fires onEnter, so the reveal is
    // only for a pointer that can hover.
    final hasHover = useHasHover();
    final isHovered = useState(false);
    final quality = move.quality;
    final color = quality == null ? null : qualityColor(quality);
    final ask = onAsk;
    final isAskShown =
        ask != null && hasHover && (isHovered.value || isSelected);

    return MouseRegion(
      onEnter: (_) => isHovered.value = true,
      onExit: (_) => isHovered.value = false,
      child: InkWell(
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
              if (isAskShown)
                _AskCoachIcon(ply: move.ply, isOnYellow: isSelected, onTap: ask)
              else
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
      ),
    );
  }
}

/// The hover reveal's Ask coach: an icon in place of the evaluation.
class _AskCoachIcon extends StatelessWidget {
  const _AskCoachIcon({
    required this.ply,
    required this.isOnYellow,
    required this.onTap,
  });

  final int ply;
  final bool isOnYellow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: context.t.analysis.coach.askMove,
      child: InkWell(
        key: E2eKeys.coachAsk(ply),
        borderRadius: AppRadii.brSm,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Icon(
            Icons.forum_outlined,
            size: 15,
            color: isOnYellow ? Palette.onPrimary : Palette.yellow,
          ),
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
    required this.isThreadOpen,
    required this.onAsk,
  });

  final MoveAnalysis move;
  final bool isThreadOpen;

  /// Opens the move's thread with the coach (EG-806).
  final VoidCallback onAsk;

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
      margin: const EdgeInsetsDirectional.fromSTEB(34, 2, 8, 6),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: variation?.step == 0 ? 0.22 : 0.1),
        borderRadius: AppRadii.brSm,
        border: BorderDirectional(start: BorderSide(color: color, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 1,
        children: [
          Row(
            children: [
              Expanded(
                child: canExplore && best != null
                    ? Semantics(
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
                    : Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        child: headline,
                      ),
              ),
              _AskCoachButton(
                ply: move.ply,
                label: l10n.coach.askMove,
                isOpen: isThreadOpen,
                onTap: onAsk,
              ),
            ],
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
