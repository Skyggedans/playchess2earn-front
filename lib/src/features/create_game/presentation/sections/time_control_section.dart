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
    required this.game,
    required this.onGameUpdated,
  });

  final Game game;
  final void Function(Game) onGameUpdated;

  bool get _timed => game.timeLimit == GameTimeLimit.limited;
  int get _base => game.time.inMinutes;
  int get _inc => game.timeIncrement.inSeconds;

  void _setLimited(bool limited) {
    onGameUpdated(game.copyWith(timeLimit: limited ? .limited : .unlimited));
  }

  void _setBase(int minutes) {
    onGameUpdated(
      game.copyWith(
        timeLimit: .limited,
        time: Duration(minutes: minutes),
      ),
    );
  }

  void _setInc(int seconds) {
    onGameUpdated(
      game.copyWith(
        timeLimit: .limited,
        timeIncrement: Duration(seconds: seconds),
      ),
    );
  }

  void _setPreset(int base, int inc) {
    onGameUpdated(
      game.copyWith(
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
                  child: Opacity(
                    opacity: _timed ? 1 : .45,
                    child: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: Palette.navy3,
                        borderRadius: AppRadii.brMd,
                        border: Border.all(color: Palette.line),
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
                                    onPlus: () => _setBase(
                                      _base < 180 ? _base + 1 : _base,
                                    ),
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
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UnlimitedBox extends StatelessWidget {
  const _UnlimitedBox({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Palette.yellow : Palette.inkDim;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 58,
        decoration: BoxDecoration(
          color: selected ? Palette.yellowFill12 : Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: selected ? Palette.yellow : Palette.line,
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
  const _SpeedBadge({required this.speed, required this.timed});

  final GameSpeedClass speed;
  final bool timed;

  @override
  Widget build(BuildContext context) {
    final color = timed ? speed.color : Palette.inkDim;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: timed ? color.withValues(alpha: .16) : Palette.navy1,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        timed
            ? speed.label(context).toUpperCase()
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
    required this.value,
    required this.unit,
    required this.onMinus,
    required this.onPlus,
  });

  final int value;
  final String unit;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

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
          _StepButton(glyph: '−', onTap: onMinus),
          const SizedBox(width: 3),
          Column(
            mainAxisSize: .min,
            children: [
              Text(
                '$value',
                style: AppText.display.copyWith(
                  fontSize: 20,
                  height: 1.1,
                  color: Palette.yellow,
                ),
              ),
              Text(
                unit.toUpperCase(),
                style: AppText.captionFaint.copyWith(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .3,
                ),
              ),
            ],
          ),
          const SizedBox(width: 3),
          _StepButton(glyph: '+', onTap: onPlus),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.glyph, required this.onTap});

  final String glyph;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Palette.navy3,
          borderRadius: BorderRadius.all(Radius.circular(7)),
        ),
        child: Text(
          glyph,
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
    required this.base,
    required this.inc,
    required this.selected,
    required this.onTap,
  });

  final int base;
  final int inc;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? Palette.yellowFill16 : Colors.transparent,
          borderRadius: const BorderRadius.all(Radius.circular(9)),
          border: Border.all(
            color: selected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Text(
          '$base+$inc',
          style: AppText.captionStrong.copyWith(
            fontSize: 12.5,
            color: selected ? Palette.yellow : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}
