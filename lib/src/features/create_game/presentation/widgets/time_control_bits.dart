import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';

/// The `∞ No limit` box that stands beside a base+increment editor.
///
/// Shared by the create-game form and the tournament wizard: both mockups draw
/// the same control, and an unlimited tournament is the same idea as an
/// unlimited game.
///
/// [isRow] lays it out as one short line — `∞ No limit` — above the timed
/// card, which is how the create-game form always draws it (EG-834, EG-840).
class NoLimitBox extends StatelessWidget {
  const NoLimitBox({
    super.key,
    required this._isSelected,
    required this._onTap,
    this._width = 58,
    this._isRow = false,
  });

  final bool _isSelected;
  final VoidCallback _onTap;
  final double _width;
  final bool _isRow;

  @override
  Widget build(BuildContext context) {
    final color = _isSelected ? Palette.yellow : Palette.inkDim;
    final glyph = Text(
      '∞',
      style: AppText.captionStrong.copyWith(
        fontSize: 22,
        height: 1,
        color: color,
      ),
    );

    // Sentence case and one line, `∞ No limit` (EG-840). The narrow column
    // the tournament wizard keeps may still wrap a long translation, but no
    // locale forces the break any more.
    final label = Text(
      context.t.home.cg.noLimit,
      textAlign: TextAlign.center,
      maxLines: _isRow ? 1 : 2,
      style: AppText.captionStrong.copyWith(
        fontSize: _isRow ? 13 : 10,
        height: 1.1,
        color: color,
      ),
    );

    return GestureDetector(
      onTap: _onTap,
      child: Container(
        width: _isRow ? null : _width,
        height: _isRow ? 40 : null,
        decoration: BoxDecoration(
          color: _isSelected ? Palette.yellowFill12 : Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: _isSelected ? Palette.yellow : Palette.line,
            width: 1.5,
          ),
        ),
        child: _isRow
            ? Row(
                mainAxisAlignment: .center,
                children: [glyph, const SizedBox(width: 8), label],
              )
            : Column(
                mainAxisAlignment: .center,
                children: [glyph, const SizedBox(height: 2), label],
              ),
      ),
    );
  }
}

/// The speed class of a time control — or `UNLIMITED`, when there is none.
///
/// Painted in the game module's speed colour unless the host hands in its own
/// [tone] — the tournament wizard does, so the badge agrees with the speed
/// headings drawn a few pixels below it in the schedule's palette.
class SpeedBadge extends StatelessWidget {
  const SpeedBadge({
    super.key,
    required this._speed,
    required this._isTimed,
    this._tone,
  });

  final GameSpeedClass _speed;
  final bool _isTimed;
  final Color? _tone;

  @override
  Widget build(BuildContext context) {
    final color = _isTimed ? _tone ?? _speed.color : Palette.inkDim;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: _isTimed ? color.withValues(alpha: .16) : Palette.navy1,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        _isTimed
            ? _speed.label(context).toUpperCase()
            : context.t.home.cg.unlimited.toUpperCase(),
        style: AppText.captionStrong.copyWith(
          fontSize: 10.5,
          letterSpacing: .3,
          color: color,
        ),
      ),
    );
  }
}
