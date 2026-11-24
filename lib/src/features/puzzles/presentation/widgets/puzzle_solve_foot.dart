import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';

/// The bar below the board: whose move it is, how the last one went, and the
/// hint button.
class PuzzleSolveFoot extends StatelessWidget {
  const PuzzleSolveFoot({
    super.key,
    required this._serve,
    required this._isWrong,
    required this._isSolved,
    required this._hintSquare,
    required this._canHint,
    required this._onHint,
  });

  final PuzzleServe _serve;
  final bool _isWrong;
  final bool _isSolved;
  final String? _hintSquare;
  final bool _canHint;
  final VoidCallback _onHint;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.solve;
    final hint = _hintSquare;

    return Row(
      children: [
        Expanded(
          child: _Tip(isWrong: _isWrong, isSolved: _isSolved, serve: _serve),
        ),
        if (hint != null) ...[
          Pill(child: Text(hint.toUpperCase())),
          const SizedBox(width: 10),
        ],
        GhostButton(
          onPressed: _canHint ? _onHint : null,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: .min,
            children: [
              const Icon(Icons.lightbulb_outline, size: 16),
              const SizedBox(width: 6),
              Text(t.hint),
              const SizedBox(width: 6),
              // Free, but it costs score — the honest framing of the trade the
              // player is making.
              Text(
                '(${t.hintCost})',
                style: AppText.caption.copyWith(color: Palette.inkFaint),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({
    required this.isWrong,
    required this.isSolved,
    required this.serve,
  });

  final bool isWrong;
  final bool isSolved;
  final PuzzleServe serve;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.solve;

    if (isSolved) {
      return Row(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.check, size: 16, color: Palette.green),
          const SizedBox(width: 6),
          Text(
            t.correct,
            style: AppText.bodyBold.copyWith(color: Palette.green),
          ),
        ],
      );
    }

    if (isWrong) {
      return Row(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.close, size: 16, color: Palette.red),
          const SizedBox(width: 6),
          Text(t.wrong, style: AppText.bodyBold.copyWith(color: Palette.red)),
        ],
      );
    }

    // Off the fen, which the board is drawn from: a paid puzzle is served
    // colour-flipped per attempt (EG-817), and the bar must name the side the
    // board actually lets move.
    final isBlackToMove = serve.fen.split(' ').elementAtOrNull(1) == 'b';
    final side = isBlackToMove ? t.blackToMove : t.whiteToMove;
    final moves = serve.moveCount <= 1
        ? t.oneMove
        : t.moveCount(count: serve.moveCount);

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: side,
            style: AppText.bodyBold.copyWith(color: Palette.yellow),
          ),
          TextSpan(text: ' · $moves', style: AppText.bodyDim),
        ],
      ),
    );
  }
}
