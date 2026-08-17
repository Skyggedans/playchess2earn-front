import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/presentation/widgets/piece_mark.dart';

/// Brand avatar: a gold chess piece on a dark tile. The piece is chosen
/// deterministically from the name, so each user keeps a stable identity.
class TileAvatar extends StatelessWidget {
  const TileAvatar({super.key, required this.name, this.size = 34});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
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
      child: PieceMark.forSeed(seed: name, size: size * 0.6),
    );
  }
}
