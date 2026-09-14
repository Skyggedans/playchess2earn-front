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
class NoLimitBox extends StatelessWidget {
  const NoLimitBox({
    super.key,
    required this._isSelected,
    required this._onTap,
    this._width = 58,
  });

  final bool _isSelected;
  final VoidCallback _onTap;
  final double _width;

  @override
  Widget build(BuildContext context) {
    final color = _isSelected ? Palette.yellow : Palette.inkDim;

    return GestureDetector(
      onTap: _onTap,
      child: Container(
        width: _width,
        decoration: BoxDecoration(
          color: _isSelected ? Palette.yellowFill12 : Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: _isSelected ? Palette.yellow : Palette.line,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: .center,
          children: [
            Text(
              '∞',
              style: AppText.captionStrong.copyWith(
                fontSize: 22,
                height: 1,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              context.t.home.cg.noLimit.toUpperCase(),
              textAlign: TextAlign.center,
              style: AppText.captionStrong.copyWith(
                fontSize: 10,
                height: 1.1,
                color: color,
              ),
            ),
          ],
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
