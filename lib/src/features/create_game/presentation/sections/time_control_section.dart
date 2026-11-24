import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/field_label.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/time_control_bits.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/shared/domain/time_control_presets.dart';

/// Below this width `No limit` is a row above the timed card, not a column
/// beside it.
const double _rowBelow = 420;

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
        FieldLabel(
          context.t.home.cg.timeControl,
          info: context.t.home.cg.timeControlInfo,
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final noLimit = NoLimitBox(
              isSelected: !_timed,
              isRow: constraints.maxWidth < _rowBelow,
              onTap: () => _setLimited(false),
            );

            final card = GestureDetector(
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
                        // The pair breaks rather than overflows. A `Row`
                        // here is handed unbounded width by the `Wrap`
                        // above it, so on a 390 phone — which reaches the
                        // layout as 325 logical pixels through the app's
                        // global scale — the seconds stepper ran 12px past
                        // the card instead of dropping to its own line.
                        Wrap(
                          runSpacing: 8,
                          crossAxisAlignment: .center,
                          children: [
                            _TimeField(
                              value: _base,
                              unit: context.t.home.cg.minUnit,
                              min: 1,
                              max: 180,
                              onChanged: _setBase,
                              onMinus: () =>
                                  _setBase(_base > 1 ? _base - 1 : _base),
                              onPlus: () =>
                                  _setBase(_base < 180 ? _base + 1 : _base),
                            ),
                            Row(
                              mainAxisSize: .min,
                              children: [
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
                                  min: 0,
                                  max: 60,
                                  onChanged: _setInc,
                                  onMinus: () =>
                                      _setInc(_inc > 0 ? _inc - 1 : _inc),
                                  onPlus: () =>
                                      _setInc(_inc < 60 ? _inc + 1 : _inc),
                                ),
                              ],
                            ),
                          ],
                        ),
                        SpeedBadge(speed: speed, isTimed: _timed),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final (minutes, seconds) in popularTimeControls)
                          _PopularChip(
                            base: minutes,
                            inc: seconds,
                            selected:
                                _timed && _base == minutes && _inc == seconds,
                            onTap: () => _setPreset(minutes, seconds),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );

            // Too narrow for a column beside the card, the box stood there
            // stretched to the card's full height and took the width the two
            // steppers needed to share a line (EG-834).
            if (constraints.maxWidth < _rowBelow) {
              return Column(
                crossAxisAlignment: .stretch,
                children: [noLimit, const SizedBox(height: 8), card],
              );
            }

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: .stretch,
                children: [
                  noLimit,
                  const SizedBox(width: 8),
                  Expanded(child: card),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

/// `.tc-num` with its steppers — a number you can type as well as nudge.
///
/// The mockup has both, and for good reason: reaching 30 from 10 is twenty taps
/// on a stepper. The typed value is clamped on submit rather than per keystroke,
/// so typing "18" on the way to "180" does not snap the field out from under
/// the caret.
class _TimeField extends HookWidget {
  const _TimeField({
    required this._value,
    required this._unit,
    required this._min,
    required this._max,
    required this._onChanged,
    required this._onMinus,
    required this._onPlus,
  });

  final int _value;
  final String _unit;
  final int _min;
  final int _max;
  final ValueChanged<int> _onChanged;
  final VoidCallback _onMinus;
  final VoidCallback _onPlus;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController(text: '$_value');
    final focus = useFocusNode();

    // The steppers and the presets both write the value; the field follows them
    // unless the caret is in it, where rewriting would fight the typist.
    useEffect(() {
      if (!focus.hasFocus && controller.text != '$_value') {
        controller.text = '$_value';
      }

      return null;
    }, [_value]);

    void commit() {
      final typed = int.tryParse(controller.text);
      final clamped = (typed ?? _value).clamp(_min, _max);

      controller.text = '$clamped';

      if (clamped != _value) {
        _onChanged(clamped);
      }
    }

    useEffect(() {
      void onFocusChange() {
        if (focus.hasFocus) {
          controller.selection = TextSelection(
            baseOffset: 0,
            extentOffset: controller.text.length,
          );
        } else {
          commit();
        }
      }

      focus.addListener(onFocusChange);

      return () => focus.removeListener(onFocusChange);
    }, [focus]);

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
              // Intrinsic, not fixed: a Wrap hands its children unbounded
              // width, so a field that is wider than its content pushes the
              // whole base+increment row past the card edge instead of
              // overflowing — silently, with nothing thrown. One digit takes
              // one digit's room; three still fit.
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 16, maxWidth: 44),
                child: IntrinsicWidth(
                  child: SizedBox(
                    height: 26,
                    child: TextField(
                      controller: controller,
                      focusNode: focus,
                      keyboardType: .number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textAlign: .center,
                      textInputAction: .done,
                      onSubmitted: (_) => commit(),
                      decoration: const InputDecoration(
                        isDense: true,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                        border: .none,
                        enabledBorder: .none,
                        focusedBorder: .none,
                      ),
                      style: AppText.display.copyWith(
                        fontSize: 20,
                        height: 1.1,
                        color: Palette.yellow,
                      ),
                    ),
                  ),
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
