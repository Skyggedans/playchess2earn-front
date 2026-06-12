import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Brand avatar: a gold chess piece on a dark tile. The piece is chosen
/// deterministically from the name, so each user keeps a stable identity.
class TileAvatar extends StatelessWidget {
  const TileAvatar({super.key, required this.name, this.size = 34});

  static const _pieces = ['♟', '♞', '♝', '♜', '♛', '♚'];

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    var hash = 0;

    for (final unit in name.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }

    final piece = _pieces[hash % _pieces.length];

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Palette.navy3, Palette.navy2],
        ),
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Text(
        piece,
        style: AppText.brandMark.copyWith(
          fontSize: size * 0.6,
          height: 1,
          shadows: const [],
        ),
      ),
    );
  }
}
