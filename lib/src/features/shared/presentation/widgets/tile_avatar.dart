import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/presentation/widgets/piece_mark.dart';

/// Brand avatar: a picture if the player has set one, otherwise a gold chess
/// piece on a dark tile. The piece is chosen deterministically from the name,
/// so somebody with no picture still keeps a stable identity.
class TileAvatar extends StatelessWidget {
  const TileAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 34,
  });

  final String name;

  /// The stored avatar, or null. A URL that fails to load falls back to the
  /// piece exactly as a missing one does — a broken picture and no picture are
  /// the same thing to look at, and this widget appears sixteen times on the
  /// players table, where a row of grey boxes would be worse than either.
  final String? imageUrl;

  final double size;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    final mark = PieceMark.forSeed(seed: name, size: size * 0.6);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        // The token that already means 9, rather than a second literal for the
        // clip to keep in step with.
        borderRadius: AppRadii.brSm,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Palette.navy3, Palette.navy2],
        ),
        border: Border.all(color: Palette.lineStrong),
      ),
      child: url == null || url.isEmpty
          ? mark
          : Image.network(
              url,
              width: size,
              height: size,
              fit: .cover,
              // The bucket accepts up to 2048 square. Sixteen of those decoded
              // at full size is a couple of hundred megabytes of texture for
              // pictures drawn at 34 logical pixels.
              cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                  .round(),
              // The bucket is a different origin, and under CanvasKit
              // `Image.network` fetches bytes and needs a CORS header to do it.
              // Without this every avatar falls back to a piece on the web and
              // nothing says why; an <img> element needs no such header.
              webHtmlElementStrategy: .fallback,
              errorBuilder: (_, _, _) => mark,
            ),
    );
  }
}
