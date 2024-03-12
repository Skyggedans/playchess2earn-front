import 'package:dot_cast/dot_cast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_xlider/flutter_xlider.dart';
import 'package:intl/intl.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class GameTimeSection extends HookWidget {
  GameTimeSection({
    // ignore: unused_element
    super.key,
    required this.game,
    required this.onGameUpdated,
  });

  final Game game;
  final void Function(Game) onGameUpdated;

  final List<double> _minutes = [
    0,
    0.25,
    0.5,
    0.75,
    1.0,
    1.5,
    ...List.generate(18, (index) => index.toDouble() + 2),
    ...List.generate(6, (index) => index.toDouble() * 5 + 20),
    ...List.generate(10, (index) => index.toDouble() * 15 + 45),
  ];

  @override
  Widget build(BuildContext context) {
    final isIncrementSliderVisible = useState(false);

    return Container(
      color: context.appColors.primarySwatch.shade700,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.gameTimeCard_title,
            style: context.titleMediumTextStyle,
          ),
          const SizedBox(
            height: 10,
          ),
          SizedBox(
            height: 30,
            child: ToggleButtonBar(
              selectedIndex: 0,
              onChangeIndex: (index) => onGameUpdated(game.copyWith(
                  timeLimit: index == 0
                      ? GameTimeLimit.unlimited
                      : GameTimeLimit.limited)),
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(MdiIcons.infinity),
                    const Spacer8(),
                    Text(context.l10n.gameTimeCard_unlimited),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(MdiIcons.clock),
                    const Spacer8(),
                    Text(context.l10n.gameTimeCard_limited),
                  ],
                ),
              ],
            ),
          ),
          if (game.timeLimit == GameTimeLimit.limited) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 40, 0, 10),
              child: FlutterSlider(
                min: 0,
                max: _minutes.length - 1,
                values: [
                  _minutes.indexOf(game.time.inMinutes.toDouble()).toDouble(),
                ],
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
                      color: context.backgroundColor,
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
                  final minutes = _minutes[cast<double>(lowerValue).truncate()];

                  final duration = Duration(
                    minutes: minutes.truncate(),
                    seconds: (60 * (minutes - minutes.truncate())).toInt(),
                  );

                  onGameUpdated(game.copyWith(
                    time: duration,
                  ));
                },
                tooltip: FlutterSliderTooltip(
                  alwaysShowTooltip: true,
                  positionOffset: FlutterSliderTooltipPositionOffset(top: -20),
                  custom: (value) {
                    final index = cast<double>(value).truncate();
                    final formatter = NumberFormat();

                    formatter.minimumFractionDigits = 0;
                    formatter.maximumFractionDigits = 2;

                    final tooltipValue = switch (value) {
                      >= 1 && <= 3 => ['¼', '½', '¾'][index - 1],
                      _ => formatter.format(_minutes[index]),
                    };

                    final tooltipText = context.l10n.minutes(tooltipValue);

                    return FractionalTranslation(
                      translation: switch (index) {
                        < 5 => const Offset(0.2, 0),
                        > 29 => const Offset(-0.2, 0),
                        _ => const Offset(0, 0),
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: 4,
                          right: 4,
                        ),
                        child: DefaultTextStyle(
                          style: context.titleLargeTextStyle!,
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
                      return context.appColors.activeToggleColor;
                    }

                    return context.appColors.primarySwatch.shade900;
                  }),
                ),
              ),
              child: _MinutesIncrementButtons(
                onSelectMinutes: (minutes) {
                  onGameUpdated(game.copyWith(
                    time: Duration(minutes: minutes),
                  ));
                },
              ),
            ),
            const Spacer10(),
            isIncrementSliderVisible.value
                ? TextButton(
                    onPressed: () {
                      isIncrementSliderVisible.value = false;

                      onGameUpdated(game.copyWith(
                        timeIncrement: Duration.zero,
                      ));
                    },
                    child: Text(context.l10n.gameTimeCard_removeIncrement),
                  )
                : TextButton(
                    onPressed: () {
                      isIncrementSliderVisible.value = true;
                    },
                    child: Text(context.l10n.gameTimeCard_addIncrement),
                  ),
            if (isIncrementSliderVisible.value)
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 30, 0, 0),
                child: FlutterSlider(
                  min: 0,
                  max: 180,
                  values: [game.timeIncrement.inSeconds.toDouble()],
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
                        color: context.backgroundColor,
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
                    final sliderValue = cast<double>(lowerValue).truncate();

                    onGameUpdated(game.copyWith(
                      timeIncrement: Duration(seconds: sliderValue),
                    ));
                  },
                  tooltip: FlutterSliderTooltip(
                    alwaysShowTooltip: true,
                    positionOffset:
                        FlutterSliderTooltipPositionOffset(top: -20),
                    custom: (value) {
                      final seconds = cast<double>(value).truncate();
                      final tooltipText = context.l10n.seconds(seconds);

                      return FractionalTranslation(
                        translation: switch (seconds) {
                          < 5 => const Offset(.2, 0),
                          > 175 => const Offset(-.2, 0),
                          _ => const Offset(0, 0),
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(
                            left: 4,
                            right: 4,
                          ),
                          child: DefaultTextStyle(
                            style: context.titleLargeTextStyle!,
                            child: Text(tooltipText),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _MinutesIncrementButtons extends StatelessWidget {
  const _MinutesIncrementButtons({
    // ignore: unused_element
    super.key,
    required this.onSelectMinutes,
  });

  final void Function(int minutes) onSelectMinutes;

  static const Map<int, Widget> _minutesIncrement = {
    1: GameSpeedIcon(gameSpeed: GameSpeed.ultraBullet),
    2: GameSpeedIcon(gameSpeed: GameSpeed.bullet),
    3: GameSpeedIcon(gameSpeed: GameSpeed.blitz),
    5: GameSpeedIcon(gameSpeed: GameSpeed.blitz),
    10: GameSpeedIcon(gameSpeed: GameSpeed.blitz),
    15: GameSpeedIcon(gameSpeed: GameSpeed.rapid),
    30: GameSpeedIcon(gameSpeed: GameSpeed.rapid),
  };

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
