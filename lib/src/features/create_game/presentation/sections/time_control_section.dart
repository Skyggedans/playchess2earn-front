import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/field_label.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';

/// Popular `base + increment` presets (minutes, seconds).
const _popularTimes = <(int, int)>[
  (1, 0),
  (3, 2),
  (5, 0),
  (10, 0),
  (15, 10),
  (30, 0),
];

/// Unlimited/limited time toggle with base + increment steppers and a row of
/// popular presets. Reads `timeLimit`, `time` and `timeIncrement` off the draft;
/// any edit also flips the draft to a limited control.
class TimeControlSection extends StatelessWidget {
  const TimeControlSection({
    super.key,
    required this._game,
    required this._onGameUpdated,
  });

  final Game _game;
  final void Function(Game) _onGameUpdated;

  bool get _timed => _game.timeLimit == GameTimeLimit.limited;
  int get _base => _game.time.inMinutes;
  int get _inc => _game.timeIncrement.inSeconds;

  void _setLimited(bool limited) {
    _onGameUpdated(_game.copyWith(timeLimit: limited ? .limited : .unlimited));
  }

  void _setBase(int minutes) {
    _onGameUpdated(
      _game.copyWith(
        timeLimit: .limited,
        time: Duration(minutes: minutes),
      ),
    );
  }

  void _setInc(int seconds) {
    _onGameUpdated(
      _game.copyWith(
        timeLimit: .limited,
        timeIncrement: Duration(seconds: seconds),
      ),
    );
  }

  void _setPreset(int base, int inc) {
    _onGameUpdated(
      _game.copyWith(
        timeLimit: .limited,
        time: Duration(minutes: base),
        timeIncrement: Duration(seconds: inc),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final speed = GameSpeedClass.fromTimeControl(_base, _inc);

    return Column(
      crossAxisAlignment: .start,
      children: [
        FieldLabel(context.t.home.cg.timeControl),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              _UnlimitedBox(selected: !_timed, onTap: () => _setLimited(false)),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => _setLimited(true),
                  child: Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: _timed ? Palette.yellowFill12 : Palette.navy3,
                      borderRadius: AppRadii.brMd,
                      border: Border.all(
                        color: _timed ? Palette.yellow : Palette.line,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: .start,
                      mainAxisSize: .min,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: .min,
                              children: [
                                _TimeField(
                                  value: _base,
                                  unit: context.t.home.cg.minUnit,
                                  onMinus: () =>
                                      _setBase(_base > 1 ? _base - 1 : _base),
                                  onPlus: () =>
                                      _setBase(_base < 180 ? _base + 1 : _base),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Text(
                                    '+',
                                    style: AppText.captionFaint.copyWith(
                                      fontSize: 20,
                                    ),
                                  ),
                                ),
                                _TimeField(
                                  value: _inc,
                                  unit: context.t.home.cg.secUnit,
                                  onMinus: () =>
                                      _setInc(_inc > 0 ? _inc - 1 : _inc),
                                  onPlus: () =>
                                      _setInc(_inc < 60 ? _inc + 1 : _inc),
                                ),
                              ],
                            ),
                            _SpeedBadge(speed: speed, timed: _timed),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            for (final p in _popularTimes)
                              _PopularChip(
                                base: p.$1,
                                inc: p.$2,
                                selected:
                                    _timed && _base == p.$1 && _inc == p.$2,
                                onTap: () => _setPreset(p.$1, p.$2),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UnlimitedBox extends StatelessWidget {
  const _UnlimitedBox({required this._selected, required this._onTap});

  final bool _selected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    final color = _selected ? Palette.yellow : Palette.inkDim;

    return GestureDetector(
      onTap: _onTap,
      child: Container(
        width: 58,
        decoration: BoxDecoration(
          color: _selected ? Palette.yellowFill12 : Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: _selected ? Palette.yellow : Palette.line,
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

class _SpeedBadge extends StatelessWidget {
  const _SpeedBadge({required this._speed, required this._timed});

  final GameSpeedClass _speed;
  final bool _timed;

  @override
  Widget build(BuildContext context) {
    final color = _timed ? _speed.color : Palette.inkDim;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: _timed ? color.withValues(alpha: .16) : Palette.navy1,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        _timed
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

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this._value,
    required this._unit,
    required this._onMinus,
    required this._onPlus,
  });

  final int _value;
  final String _unit;
  final VoidCallback _onMinus;
  final VoidCallback _onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          _StepButton(glyph: '−', onTap: _onMinus),
          const SizedBox(width: 3),
          Column(
            mainAxisSize: .min,
            children: [
              Text(
                '$_value',
                style: AppText.display.copyWith(
                  fontSize: 20,
                  height: 1.1,
                  color: Palette.yellow,
                ),
              ),
              Text(
                _unit.toUpperCase(),
                style: AppText.captionFaint.copyWith(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .3,
                ),
              ),
            ],
          ),
          const SizedBox(width: 3),
          _StepButton(glyph: '+', onTap: _onPlus),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this._glyph, required this._onTap});

  final String _glyph;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Palette.navy3,
          borderRadius: BorderRadius.all(Radius.circular(7)),
        ),
        child: Text(
          _glyph,
          style: AppText.captionStrong.copyWith(
            fontSize: 16,
            height: 1,
            color: Palette.yellow,
          ),
        ),
      ),
    );
  }
}

class _PopularChip extends StatelessWidget {
  const _PopularChip({
    required this._base,
    required this._inc,
    required this._selected,
    required this._onTap,
  });

  final int _base;
  final int _inc;
  final bool _selected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: _selected ? Palette.yellowFill16 : Colors.transparent,
          borderRadius: const BorderRadius.all(Radius.circular(9)),
          border: Border.all(
            color: _selected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Text(
          '$_base+$_inc',
          style: AppText.captionStrong.copyWith(
            fontSize: 12.5,
            color: _selected ? Palette.yellow : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}
