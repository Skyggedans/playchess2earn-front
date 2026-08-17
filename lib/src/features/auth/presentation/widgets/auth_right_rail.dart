import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/piece_role.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// A scattered piece on the decorative rail board: which cell, which piece, and
/// whether it reads as a "white" (pale) or gold one. The pieces are the flat
/// brand vectors, tinted — a Unicode glyph would come back as a grey
/// colour-emoji piece wherever that font wins the fallback.
typedef _RailPiece = ({int cell, PieceRole role, bool isWhite});

const List<_RailPiece> _railPieces = [
  (cell: 11, role: .queen, isWhite: false),
  (cell: 19, role: .pawn, isWhite: false),
  (cell: 21, role: .knight, isWhite: false),
  (cell: 28, role: .king, isWhite: true),
  (cell: 36, role: .pawn, isWhite: true),
  (cell: 42, role: .rook, isWhite: false),
  (cell: 44, role: .pawn, isWhite: true),
];

/// The decorative right column of the auth split (mockup `RightRail`): a tilted
/// chessboard fading into the navy background, over a footer of trust marks.
/// Purely atmospheric — hidden from assistive tech and dropped on narrow widths.
class AuthRightRail extends StatelessWidget {
  const AuthRightRail({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Palette.navy0,
          border: Border(left: BorderSide(color: Palette.line)),
        ),
        child: Stack(
          fit: .expand,
          children: [
            const _RailGlow(),
            // Clipped to the rail so the tilt's near edge can't spill into the
            // form pane on the left.
            Positioned.fill(
              child: ClipRect(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // The board covers ~60% of the plane, centred with clear
                    // navy margins on every side; the radial mask — applied to
                    // the board itself — keeps a dense core and dissolves the
                    // edges into the navy well before the clip, so no edge is cut
                    // hard.
                    final side = constraints.biggest.longestSide * 0.62;

                    return Center(
                      child: SizedBox.square(
                        dimension: side,
                        child: Transform(
                          alignment: .center,
                          // Tilt AWAY from the viewer (top edge recedes), gentle
                          // perspective so cells barely foreshorten.
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0007)
                            ..rotateX(-0.42)
                            ..rotateZ(-0.18),
                          child: ShaderMask(
                            blendMode: .dstIn,
                            // Circular fade from the centre: dense core, edges
                            // fully dissolved before the board's own border.
                            shaderCallback: (rect) => const RadialGradient(
                              radius: 0.72,
                              colors: [
                                Colors.black,
                                Colors.black,
                                Colors.transparent,
                              ],
                              stops: [0, 0.3, 0.82],
                            ).createShader(rect),
                            child: const _RailBoard(),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const Align(
              alignment: .bottomCenter,
              child: SizedBox(
                height: 260,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: .topCenter,
                      end: .bottomCenter,
                      colors: [Colors.transparent, Palette.navy0],
                    ),
                  ),
                  child: SizedBox.expand(),
                ),
              ),
            ),
            const Align(alignment: .bottomLeft, child: _RailFooter()),
          ],
        ),
      ),
    );
  }
}

class _RailGlow extends StatelessWidget {
  const _RailGlow();

  @override
  Widget build(BuildContext context) {
    // Rail-sized radial washes with a gradual full-radius falloff: a soft
    // ambient gold halo over the upper board (not a tight corner blob) and a
    // cool blue lift from the lower left.
    return Stack(
      fit: .expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.3, -0.45),
              radius: 0.85,
              colors: [
                Palette.yellow.withValues(alpha: .16),
                Palette.yellow.withValues(alpha: 0),
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-0.7, 0.8),
              radius: 0.8,
              colors: [
                Palette.blue.withValues(alpha: .11),
                Palette.blue.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RailBoard extends StatelessWidget {
  const _RailBoard();

  @override
  Widget build(BuildContext context) {
    // Fills whatever size the parent gives it, so the board can be stretched to
    // any scale.
    return Column(
      children: [
        for (final row in Iterable<int>.generate(8))
          Expanded(
            child: Row(
              children: [
                for (final col in Iterable<int>.generate(8))
                  Expanded(child: _RailCell(index: row * 8 + col)),
              ],
            ),
          ),
      ],
    );
  }
}

class _RailCell extends StatelessWidget {
  const _RailCell({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final row = index ~/ 8;
    final col = index % 8;
    final isLight = (row + col).isEven;
    final piece = _railPieces.where((p) => p.cell == index).firstOrNull;

    return DecoratedBox(
      // Dark squares darken the flat navy backdrop and light squares lift it, so
      // the checker reads from fill contrast alone — no per-cell border, whose
      // foreshortened horizontal edges read as bands under the pieces.
      decoration: BoxDecoration(
        color: isLight
            ? Palette.ink.withValues(alpha: .05)
            : Colors.black.withValues(alpha: .16),
      ),
      child: piece == null
          ? const SizedBox.expand()
          : LayoutBuilder(
              builder: (context, c) {
                return Center(
                  child: PieceMark(
                    role: piece.role,
                    size: c.biggest.shortestSide * 0.62,
                    color: piece.isWhite
                        ? Palette.ink.withValues(alpha: .5)
                        : Palette.yellow.withValues(alpha: .72),
                  ),
                );
              },
            ),
    );
  }
}

class _RailFooter extends StatelessWidget {
  const _RailFooter();

  @override
  Widget build(BuildContext context) {
    final t = context.t.auth.rail;

    return Padding(
      padding: const EdgeInsets.fromLTRB(56, 0, 56, 48),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          crossAxisAlignment: .start,
          mainAxisSize: .min,
          children: [
            Text(
              t.tagline,
              style: AppText.display.copyWith(fontSize: 29, height: 1.25),
            ),
            const SizedBox(height: 13),
            Text(t.stat, style: AppText.body.copyWith(color: Palette.inkDim)),
            const SizedBox(height: 22),
            Wrap(
              spacing: 22,
              runSpacing: 12,
              children: [
                _RailMark(
                  icon: Icons.verified_user_outlined,
                  label: t.markAntiCheat,
                ),
                _RailMark(icon: Icons.bolt_outlined, label: t.markWithdrawals),
                _RailMark(icon: Icons.public, label: t.markLicensed),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RailMark extends StatelessWidget {
  const _RailMark({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        Icon(icon, size: 15, color: Palette.yellow),
        const SizedBox(width: 8),
        Text(label, style: AppText.captionMedium.copyWith(fontSize: 12.5)),
      ],
    );
  }
}
