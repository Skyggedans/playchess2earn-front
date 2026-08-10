import 'dart:ui';

import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';

/// The pre-game backdrop: the player's own board, blurred and dimmed, with the
/// current card floating over it.
///
/// Shared by all three pre-game states so the transitions between them read as
/// one screen changing its mind rather than three screens replacing each other —
/// which is what the mockup's lobby stage does.
class MatchmakingStage extends ConsumerWidget {
  const MatchmakingStage({super.key, required this._child});

  final Widget _child;

  /// A lively middlegame so the blurred backdrop still reads as a chessboard
  /// rather than an empty grid.
  static const _backdropFen =
      'r1bqk2r/pppp1ppp/2n2n2/2b1p3/2B1P3/2N2N2/PPPP1PPP/R1BQK2R w KQkq - 0 1';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(boardAppearanceProvider);

    return ColoredBox(
      color: Palette.navy1,
      child: Stack(
        alignment: .center,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Opacity(
                  opacity: 0.5,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                    child: ColorFiltered(
                      colorFilter: const ColorFilter.matrix(_dim),
                      child: cg.StaticChessboard(
                        size: 520,
                        orientation: dc.Side.white,
                        fen: _backdropFen,
                        settings: cg.StaticChessboardSettings(
                          colorScheme: appearance.colorScheme,
                          pieceAssets: appearance.pieceAssets,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
            child: Center(child: _child),
          ),
        ],
      ),
    );
  }

  /// Brightness 0.4 with a little desaturation — the mockup's
  /// `brightness(.4) saturate(.7)` on the lobby backdrop.
  static const List<double> _dim = [
    0.4 * (0.7 + 0.3 * 0.213), 0.4 * 0.3 * 0.715, 0.4 * 0.3 * 0.072, 0, 0, //
    0.4 * 0.3 * 0.213, 0.4 * (0.7 + 0.3 * 0.715), 0.4 * 0.3 * 0.072, 0, 0, //
    0.4 * 0.3 * 0.213, 0.4 * 0.3 * 0.715, 0.4 * (0.7 + 0.3 * 0.072), 0, 0, //
    0, 0, 0, 1, 0, //
  ];
}
