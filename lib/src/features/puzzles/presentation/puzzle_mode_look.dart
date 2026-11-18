import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';

/// How a mode presents itself everywhere it is named: its glyph, its accent and
/// its copy. One place, so the hub card, the entry dialog, the solve head and
/// the result card can never disagree on what "Rush Bet" looks like.
extension PuzzleModeLook on PuzzleMode {
  IconData get icon => switch (this) {
    .free => Icons.extension_outlined,
    .rush => Icons.local_fire_department_outlined,
    .duel => Icons.bolt_outlined,
    .race => Icons.flag_outlined,
    .tournament => Icons.emoji_events_outlined,
    .unknown => Icons.help_outline,
  };

  Color get accent => switch (this) {
    .free => Palette.blueBright,
    .rush => Palette.red,
    // `--bet-1`, the duel's own pink (`data.jsx`), never the brand gold.
    .duel => Palette.bet1,
    .race => Palette.green,
    .tournament => Palette.yellowBright,
    .unknown => Palette.inkDim,
  };

  ({String name, String tagline, String blurb}) copy(BuildContext context) {
    final t = context.t.puzzles.modes;

    return switch (this) {
      .free => (
        name: t.free.name,
        tagline: t.free.tagline,
        blurb: t.free.blurb,
      ),
      .rush => (
        name: t.rush.name,
        tagline: t.rush.tagline,
        blurb: t.rush.blurb,
      ),
      .duel => (
        name: t.duel.name,
        tagline: t.duel.tagline,
        blurb: t.duel.blurb,
      ),
      .race => (
        name: t.race.name,
        tagline: t.race.tagline,
        blurb: t.race.blurb,
      ),
      .tournament => (
        name: t.tournament.name,
        tagline: t.tournament.tagline,
        blurb: t.tournament.blurb,
      ),
      .unknown => (name: '', tagline: '', blurb: ''),
    };
  }
}

/// The mode's glyph and localized name on one line, in the mode's accent —
/// the mockup's `{mode.glyph} {mode.name}`.
class PuzzleModeLabel extends StatelessWidget {
  const PuzzleModeLabel({
    super.key,
    required this._mode,
    this._style,
    this._iconSize = 15,
  });

  final PuzzleMode _mode;

  /// The text style before the accent is applied; a strong caption by default.
  final TextStyle? _style;

  final double _iconSize;

  @override
  Widget build(BuildContext context) {
    final accent = _mode.accent;

    return Row(
      mainAxisSize: .min,
      children: [
        Icon(_mode.icon, size: _iconSize, color: accent),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            _mode.copy(context).name,
            overflow: .ellipsis,
            style: (_style ?? AppText.captionStrong).copyWith(color: accent),
          ),
        ),
      ],
    );
  }
}
