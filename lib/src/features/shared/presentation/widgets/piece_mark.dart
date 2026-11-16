import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/piece_role.dart';

/// A chess piece drawn as a flat, tinted silhouette from the bundled piece
/// vector — the gold pawn of the logo, in the shape the board itself draws.
///
/// Every decorative piece in the app comes from here. A Unicode piece glyph
/// (U+265A–U+265F) is not an option: on the platforms that map that range to a
/// colour-emoji font — Linux and Android among them, and Chrome on both — the
/// text colour is ignored and a grey 3-D piece appears in place of the brand
/// gold.
///
/// [size] is the box the piece is drawn in, and is a drop-in for the `fontSize`
/// a glyph would have had: both the vector and the glyph fill about three
/// quarters of it.
class PieceMark extends StatelessWidget {
  const PieceMark({
    super.key,
    required this.role,
    this.size = defaultSize,
    this.color = Palette.yellow,
  });

  /// The piece chosen deterministically from [seed], so a player without a
  /// picture keeps one piece for their name.
  PieceMark.forSeed({
    super.key,
    required String seed,
    this.size = defaultSize,
    this.color = Palette.yellow,
  }) : role = _roleForSeed(seed);

  /// The size of the brand mark beside the wordmark (`BrandMark`).
  static const double defaultSize = 26;

  final PieceRole role;
  final double size;
  final Color color;

  static PieceRole _roleForSeed(String seed) {
    final hash = seed.codeUnits.fold(
      0,
      (acc, unit) => (acc * 31 + unit) & 0x7fffffff,
    );

    return PieceRole.values[hash % PieceRole.values.length];
  }

  @override
  Widget build(BuildContext context) {
    final asset = switch (role) {
      .pawn => 'P',
      .rook => 'R',
      .knight => 'N',
      .bishop => 'B',
      .queen => 'Q',
      .king => 'K',
    };

    return SvgPicture.asset(
      'assets/svg/$asset.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, .srcIn),
    );
  }
}
