import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';

/// Accent colour for each move-quality tier, mildest to worst.
Color qualityColor(MoveQuality quality) => switch (quality) {
  MoveQuality.inaccuracy => Palette.yellow,
  MoveQuality.mistake => Palette.redSoft,
  MoveQuality.blunder => Palette.red,
};

/// The chess annotation glyph for each move-quality tier (`?!`, `?`, `??`).
String qualityTag(MoveQuality quality) => switch (quality) {
  MoveQuality.inaccuracy => '?!',
  MoveQuality.mistake => '?',
  MoveQuality.blunder => '??',
};

/// Formats a White-point-of-view evaluation like the eval bar: `+1.2`, `-0.3`,
/// `M3` (white mates) or `-M2` (black mates).
String formatEvaluation({int? cp, int? mate}) {
  if (mate != null) {
    return mate >= 0 ? 'M$mate' : '-M${mate.abs()}';
  }

  if (cp == null) {
    return '0.0';
  }

  final pawns = cp / 100;

  return pawns > 0 ? '+${pawns.toStringAsFixed(1)}' : pawns.toStringAsFixed(1);
}

/// A move as a reader names it: its number, the dots for Black's, and the
/// move — `12. Nf3`, `12... Nxe4`.
String moveLabel(MoveAnalysis move) {
  final number = (move.ply + 1) ~/ 2;
  final dots = move.side == .black ? '...' : '.';

  return '$number$dots ${move.san ?? move.uci ?? ''}';
}
