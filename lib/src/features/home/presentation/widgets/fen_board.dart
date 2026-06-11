import 'package:flutter/widgets.dart';

/// A static 8×8 board rendered from a FEN's piece-placement field, mirroring the
/// design bundle's lightweight `Board` (`chess.jsx`): a grid of squares with
/// unicode glyphs, not an interactive chessground. Used for live-game previews.
class FenBoard extends StatelessWidget {
  const FenBoard({super.key, required this.fen, this.size = 260});

  final String fen;
  final double size;

  static const _light = Color(0xFFECE3D4); // --sq-light
  static const _dark = Color(0xFFB9A888); // --sq-dark
  static const _white = Color(0xFFF6EFE4); // --pw
  static const _black = Color(0xFF14183A); // --pb

  static const _glyph = {
    'K': '♚',
    'Q': '♛',
    'R': '♜',
    'B': '♝',
    'N': '♞',
    'P': '♟',
  };

  List<String?> _parse() {
    final placement = fen.split(' ').first;
    final cells = <String?>[];

    for (final ch in placement.split('')) {
      if (ch == '/') {
        continue;
      }

      final digit = int.tryParse(ch);

      if (digit != null) {
        cells.addAll(List<String?>.filled(digit, null));
      } else {
        cells.add(ch);
      }
    }

    return cells;
  }

  @override
  Widget build(BuildContext context) {
    final cells = _parse();
    final cell = size / 8;

    return ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(10)),
      child: SizedBox(
        width: size,
        height: size,
        child: GridView.count(
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 8,
          children: [
            for (var i = 0; i < 64; i++)
              _Square(
                light: (i ~/ 8 + i % 8).isEven,
                piece: i < cells.length ? cells[i] : null,
                size: cell,
              ),
          ],
        ),
      ),
    );
  }
}

class _Square extends StatelessWidget {
  const _Square({required this.light, required this.piece, required this.size});

  final bool light;
  final String? piece;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isWhite = piece != null && piece == piece!.toUpperCase();
    final glyph = piece == null ? null : FenBoard._glyph[piece!.toUpperCase()];

    return ColoredBox(
      color: light ? FenBoard._light : FenBoard._dark,
      child: glyph == null
          ? null
          : Center(
              child: Text(
                glyph,
                style: TextStyle(
                  fontSize: size * 0.82,
                  height: 1,
                  color: isWhite ? FenBoard._white : FenBoard._black,
                  shadows: const [
                    Shadow(
                      color: Color(0x52000000),
                      blurRadius: 2,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
