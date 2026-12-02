import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/domain/engine_line.dart';
import 'package:playchess2earn/src/features/analysis/domain/mistake_drills.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_format.dart';
import 'package:playchess2earn/src/features/game/integration/board_position_adapter.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';

/// Learn from mistakes (EG-869): the player's own [drills] one after the
/// other, each the position before a bad move, to find the engine's move in.
/// Nothing is asked of an engine here — the stored analysis already holds
/// every answer.
Future<void> showLearnFromMistakesDialog(
  BuildContext context, {
  required List<MistakeDrill> drills,
}) => showDialog<void>(
  context: context,
  builder: (_) => _LearnFromMistakesDialog(drills: drills),
);

/// Where the player stands on the drill in front of them.
enum _DrillPhase {
  /// Their move to make.
  solving,

  /// They played the engine's move.
  found,

  /// They played something else.
  missed,

  /// They asked for the engine's move, and the board plays it.
  shown,
}

class _LearnFromMistakesDialog extends HookWidget {
  const _LearnFromMistakesDialog({required this._drills});

  final List<MistakeDrill> _drills;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis.learn;
    final index = useState(0);
    final phase = useState(_DrillPhase.solving);
    final attempt = useState(0);
    final played = useState<String?>(null);
    final foundCount = useState(0);
    final total = _drills.length;
    final isFinished = index.value >= total;

    void advance() {
      index.value += 1;
      attempt.value = 0;
      played.value = null;
      phase.value = .solving;
    }

    void judge(MistakeDrill drill, String uci) {
      played.value = uci;

      if (isBestMoveOf(drill, uci)) {
        foundCount.value += 1;
        phase.value = .found;

        return;
      }

      phase.value = .missed;
    }

    void retry() {
      attempt.value += 1;
      played.value = null;
      phase.value = .solving;
    }

    void showBest(MistakeDrill drill) {
      played.value = drill.move.bestMove;
      phase.value = .shown;
    }

    // The dialog owns this route, so its own context is the one to pop.
    void close() => Navigator.of(context).pop();

    return Dialog(
      backgroundColor: Palette.navy2,
      insetPadding: const EdgeInsets.all(16),
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(l10n.title, style: AppText.h3)),
                  if (!isFinished)
                    Text(
                      l10n.progress(current: index.value + 1, total: total),
                      style: AppText.captionStrong.copyWith(
                        color: Palette.inkDim,
                      ),
                    ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: close,
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Palette.inkDim,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (isFinished)
                _Summary(found: foundCount.value, total: total, onDone: close)
              else
                _Drill(
                  drill: _drills[index.value],
                  phase: phase.value,
                  attempt: attempt.value,
                  played: played.value,
                  onMove: (uci) => judge(_drills[index.value], uci),
                  onRetry: retry,
                  onShow: () => showBest(_drills[index.value]),
                  onNext: advance,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One bad move to make good: what was played, the board, and how the
/// attempt went.
class _Drill extends StatelessWidget {
  const _Drill({
    required this._drill,
    required this._phase,
    required this._attempt,
    required this._played,
    required this._onMove,
    required this._onRetry,
    required this._onShow,
    required this._onNext,
  });

  final MistakeDrill _drill;
  final _DrillPhase _phase;

  /// How many times the position has been set up again, so the board starts
  /// afresh on a retry.
  final int _attempt;

  /// The move on the board — the player's, or the engine's once shown.
  final String? _played;
  final ValueChanged<String> _onMove;
  final VoidCallback _onRetry;
  final VoidCallback _onShow;
  final VoidCallback _onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis.learn;
    final move = _drill.move;
    final quality = move.quality;
    final number = (move.ply + 1) ~/ 2;

    final label =
        '${move.san ?? move.uci ?? ''}${quality == null ? '' : qualityTag(quality)}';

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Text(
          l10n.prompt(number: number, move: label),
          style: AppText.bodyStrong,
        ),
        const SizedBox(height: 12),
        _DrillBoard(
          drill: _drill,
          phase: _phase,
          attempt: _attempt,
          played: _played,
          onMove: _onMove,
        ),
        const SizedBox(height: 14),
        _DrillFeedback(
          drill: _drill,
          phase: _phase,
          onRetry: _onRetry,
          onShow: _onShow,
          onNext: _onNext,
        ),
      ],
    );
  }
}

/// The board: the position before the bad move while it is the player's to
/// find, then the position the move on it led to. Always the player's way up.
class _DrillBoard extends StatelessWidget {
  const _DrillBoard({
    required this._drill,
    required this._phase,
    required this._attempt,
    required this._played,
    required this._onMove,
  });

  final MistakeDrill _drill;
  final _DrillPhase _phase;
  final int _attempt;
  final String? _played;
  final ValueChanged<String> _onMove;

  @override
  Widget build(BuildContext context) {
    final fen = _drill.fenBefore;
    final played = _played;

    final after = _phase == .solving || played == null
        ? null
        : positionStateAfterUci(fen, played);

    return AspectRatio(
      aspectRatio: 1,
      child: switch (after) {
        // Read-only, and seated nowhere, so it is turned by hand.
        final after? => RawBoard(
          key: ValueKey('${_drill.move.ply}:$_attempt:$played'),
          gameState: after,
          isFlipped: _drill.move.side == .black,
        ),
        // The side to move is the player, which seats the board their way.
        null => RawBoard(
          key: ValueKey('${_drill.move.ply}:$_attempt'),
          gameState: positionStateFromFen(fen),
          onMove: (from, to, uci, {promotion}) => _onMove(uci),
        ),
      },
    );
  }
}

/// What to do now: the task, the verdict on the move, and its actions.
class _DrillFeedback extends StatelessWidget {
  const _DrillFeedback({
    required this._drill,
    required this._phase,
    required this._onRetry,
    required this._onShow,
    required this._onNext,
  });

  final MistakeDrill _drill;
  final _DrillPhase _phase;
  final VoidCallback _onRetry;
  final VoidCallback _onShow;
  final VoidCallback _onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis.learn;
    final best = _drill.move.bestMove ?? '';
    final bestSan = sanOf(_drill.fenBefore, best) ?? best;

    return switch (_phase) {
      .solving => Text(
        l10n.task,
        style: AppText.caption.copyWith(color: Palette.inkDim),
      ),
      .found => _Verdict(
        text: l10n.found,
        color: Palette.green,
        actions: [GoldButton(onPressed: _onNext, child: Text(l10n.next))],
      ),
      .missed => _Verdict(
        text: l10n.notQuite,
        color: Palette.red,
        actions: [
          GhostButton(onPressed: _onRetry, child: Text(l10n.retry)),
          GhostButton(onPressed: _onShow, child: Text(l10n.showMe)),
          GhostButton(onPressed: _onNext, child: Text(l10n.skip)),
        ],
      ),
      .shown => _Verdict(
        text: context.t.analysis.bestWas(move: bestSan),
        color: Palette.yellow,
        actions: [GoldButton(onPressed: _onNext, child: Text(l10n.next))],
      ),
    };
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({
    required this._text,
    required this._color,
    required this._actions,
  });

  final String _text;
  final Color _color;
  final List<Widget> _actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Text(_text, style: AppText.bodyStrong.copyWith(color: _color)),
        Wrap(spacing: 8, runSpacing: 8, alignment: .end, children: _actions),
      ],
    );
  }
}

/// The end of the round of drills: how many of them were found.
class _Summary extends StatelessWidget {
  const _Summary({
    required this._found,
    required this._total,
    required this._onDone,
  });

  final int _found;
  final int _total;
  final VoidCallback _onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis.learn;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      spacing: 14,
      children: [
        Text(l10n.summaryTitle, style: AppText.bodyStrong),
        Text(
          l10n.summary(found: _found, total: _total),
          style: AppText.body.copyWith(
            color: _found == _total ? Palette.green : Palette.ink,
          ),
        ),
        Align(
          alignment: .centerRight,
          child: GoldButton(onPressed: _onDone, child: Text(l10n.done)),
        ),
      ],
    );
  }
}
