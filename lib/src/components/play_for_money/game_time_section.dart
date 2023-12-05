import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_xlider/flutter_xlider.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/types/types.dart';
import 'package:playchess2earn/src/utils/utils.dart';
import 'package:time/time.dart';

const Map<int, Widget> _minutesIncrement = {
  1: GameTypeIcon(gameType: GameType.ultraBullet),
  2: GameTypeIcon(gameType: GameType.ultraBullet),
  3: GameTypeIcon(gameType: GameType.blitz),
  5: GameTypeIcon(gameType: GameType.blitz),
  10: GameTypeIcon(gameType: GameType.rapid),
  15: GameTypeIcon(gameType: GameType.rapid),
  30: GameTypeIcon(gameType: GameType.classic),
};

class GameTimeSection extends StatefulWidget {
  const GameTimeSection({
    // ignore: unused_element
    super.key,
    required this.onChangeGameTime,
    required this.onChangeGameDuration,
  });

  final void Function(GameTime gameTime) onChangeGameTime;
  final void Function(Duration gameDuration) onChangeGameDuration;

  @override
  State<GameTimeSection> createState() => _GameTimeSectionState();
}

class _GameTimeSectionState extends State<GameTimeSection> {
  bool _isSecsIncrementSliderVisible = false;
  Duration _durationInMinutes = const Duration();
  int _minsValue = 0;
  int _secsValue = 0;

  final List<double> _minutes = [
    0,
    0.25,
    0.5,
    0.75,
    1.0,
    1.5,
    ...List.generate(29, (index) => index.toDouble() + 2)
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.theme.appColors.primarySwatch.shade700,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.gameTimeCard$title,
            style: context.theme.textTheme.titleMedium,
          ),
          const SizedBox(
            height: 10,
          ),
          SizedBox(
            height: 30,
            child: ToggleButtonBar(
              selectedIndex: 0,
              onChangeIndex: (index) {
                widget.onChangeGameTime(
                    index == 0 ? GameTime.unlimited : GameTime.limited);
              },
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(MdiIcons.infinity),
                    const Spacer8(),
                    Text(context.l10n.gameTimeCard$unlimited),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(MdiIcons.clock),
                    const Spacer8(),
                    Text(context.l10n.gameTimeCard$limited),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 40, 0, 10),
            child: FlutterSlider(
              min: 0,
              max: 34,
              values: [_minsValue.toDouble()],
              handlerHeight: 14,
              handlerWidth: 14,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomRight: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
              handler: FlutterSliderHandler(
                child: Container(
                  height: 14,
                  width: 14,
                  decoration: BoxDecoration(
                    color: context.theme.colorScheme.background,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              trackBar: FlutterSliderTrackBar(
                activeTrackBarHeight: 8,
                inactiveTrackBarHeight: 8,
                activeTrackBar: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: Colors.white,
                ),
                inactiveTrackBar: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: Colors.white,
                ),
              ),
              onDragCompleted: (handlerIndex, lowerValue, upperValue) {
                final minutes = _minutes[lowerValue];

                final duration = Duration(
                  minutes: minutes.truncate(),
                  seconds: (60 * (minutes - minutes.truncate())).toInt(),
                );

                setState(() {
                  _minsValue = lowerValue;
                  _secsValue = 0;
                  _durationInMinutes = duration;
                });

                widget.onChangeGameDuration(duration);
              },
              tooltip: FlutterSliderTooltip(
                alwaysShowTooltip: true,
                positionOffset: FlutterSliderTooltipPositionOffset(top: -20),
                custom: (value) {
                  final tooltipValue = switch (value) {
                    >= 1 && <= 3 => ['¼', '½', '¾'][value - 1],
                    _ => _minutes[value].toString(),
                  };

                  final tooltipText = context.l10n.minutes(tooltipValue);

                  return FractionalTranslation(
                    translation: switch (value) {
                      < 5 => const Offset(0.2, 0),
                      > 29 => const Offset(-0.2, 0),
                      _ => const Offset(0, 0),
                    },
                    // translation: const Offset(0, 0),
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: 4,
                        right: 4,
                      ),
                      child: DefaultTextStyle(
                        style: context.theme.textTheme.titleLarge!,
                        child: Text(tooltipText),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          FilledButtonTheme(
            data: FilledButtonThemeData(
              style: context.theme.filledButtonTheme.style!.copyWith(
                padding: const MaterialStatePropertyAll(
                  EdgeInsets.only(
                    left: 6,
                    right: 6,
                  ),
                ),
                shape: const MaterialStatePropertyAll(
                  StadiumBorder(),
                ),
                backgroundColor: MaterialStateProperty.resolveWith((states) {
                  if (states.contains(MaterialState.hovered)) {
                    return context.theme.appColors.activeToggleColor;
                  }

                  return context.theme.appColors.primarySwatch.shade900;
                }),
              ),
            ),
            child: _MinutesIncrementButtons(
              onSelectMinutes: (minutes) {
                setState(() {
                  _durationInMinutes = Duration(minutes: minutes);
                  _minsValue = _minutes.indexOf(minutes.toDouble());
                  _secsValue = 0;
                });
              },
            ),
          ),
          const Spacer10(),
          _isSecsIncrementSliderVisible
              ? TextButton(
                  onPressed: () {
                    setState(() {
                      _secsValue = 0;
                      _isSecsIncrementSliderVisible = false;
                      widget.onChangeGameDuration(_durationInMinutes);
                    });
                  },
                  child: Text(context.l10n.gameTimeCard$removeIncrement),
                )
              : TextButton(
                  onPressed: () {
                    setState(() {
                      _isSecsIncrementSliderVisible = true;
                    });
                  },
                  child: Text(context.l10n.gameTimeCard$addIncrement),
                ),
          if (_isSecsIncrementSliderVisible)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 30, 0, 0),
              child: FlutterSlider(
                min: 0,
                max: 180,
                values: [_secsValue.toDouble()],
                handlerHeight: 14,
                handlerWidth: 14,
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.only(
                    bottomRight: Radius.circular(4),
                    topRight: Radius.circular(4),
                  ),
                ),
                handler: FlutterSliderHandler(
                  child: Container(
                    height: 14,
                    width: 14,
                    decoration: BoxDecoration(
                      color: context.theme.colorScheme.background,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                trackBar: FlutterSliderTrackBar(
                  activeTrackBarHeight: 8,
                  inactiveTrackBarHeight: 8,
                  activeTrackBar: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: Colors.white,
                  ),
                  inactiveTrackBar: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: Colors.white,
                  ),
                ),
                onDragCompleted: (handlerIndex, lowerValue, upperValue) {
                  final overallDuration =
                      _durationInMinutes + (lowerValue as int).seconds;

                  setState(() {
                    _secsValue = lowerValue;
                  });

                  widget.onChangeGameDuration(overallDuration);
                },
                tooltip: FlutterSliderTooltip(
                  alwaysShowTooltip: true,
                  positionOffset: FlutterSliderTooltipPositionOffset(top: -20),
                  custom: (value) {
                    final tooltipText = context.l10n.seconds(value);

                    return FractionalTranslation(
                      translation: switch (value) {
                        < 5 => const Offset(0.2, 0),
                        > 175 => const Offset(-0.2, 0),
                        _ => const Offset(0, 0),
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: 4,
                          right: 4,
                        ),
                        child: DefaultTextStyle(
                          style: context.theme.textTheme.titleLarge!,
                          child: Text(tooltipText),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MinutesIncrementButtons extends StatelessWidget {
  const _MinutesIncrementButtons({
    super.key,
    required this.onSelectMinutes,
  });

  final void Function(int minutes) onSelectMinutes;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: _minutesIncrement.entries
          .map(
            (entry) => FilledButton(
              onPressed: () {
                onSelectMinutes(entry.key);
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  entry.value,
                  const SizedBox(
                    width: 6,
                  ),
                  Text(
                    context.l10n.minutes(entry.key.toString()),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}
