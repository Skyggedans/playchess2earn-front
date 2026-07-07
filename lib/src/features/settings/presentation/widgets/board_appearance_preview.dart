import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/domain/enums/settings_enums.dart';

/// A small non-interactive board previewing the selected piece set + board
/// theme together — the same chessground renderer used in real games.
class BoardAppearancePreview extends StatelessWidget {
  const BoardAppearancePreview({
    super.key,
    required this.pieceSet,
    required this.theme,
    this.size = 176,
  });

  final ChessPieceSet pieceSet;
  final ChessBoardTheme theme;
  final double size;

  /// A lively middlegame position so several distinct pieces are on show.
  static const _sampleFen =
      'r1bqk2r/pppp1ppp/2n2n2/2b1p3/2B1P3/2N2N2/PPPP1PPP/R1BQK2R w KQkq - 0 1';

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.yellow, width: 2),
      ),
      child: cg.StaticChessboard(
        size: size,
        orientation: dc.Side.white,
        fen: _sampleFen,
        settings: cg.StaticChessboardSettings(
          colorScheme: theme.colorScheme,
          pieceAssets: pieceSet.assets,
        ),
      ),
    );
  }
}
