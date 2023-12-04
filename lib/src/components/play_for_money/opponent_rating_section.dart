import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_xlider/flutter_xlider.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/types/types.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class OpponentRatingSection extends StatelessWidget {
  const OpponentRatingSection({
    // ignore: unused_element
    super.key,
    required this.onGameSideChaged,
  });

  final void Function(GameSide gameSide) onGameSideChaged;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.theme.appColors.primarySwatch.shade700,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.opponentRatingCard$title,
            style: context.theme.textTheme.titleMedium,
          ),
          const _RatingRangeSlider(),
          Text(
            context.l10n.opponentRatingCard$selectChessColor,
            style: context.theme.textTheme.titleMedium,
          ),
          const SizedBox(
            height: 10,
          ),
          Container(
            constraints: const BoxConstraints.tightForFinite(),
            child: GameSideButtonBar(
              onChanged: onGameSideChaged,
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingRangeSlider extends StatelessWidget {
  const _RatingRangeSlider({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    const bigLine = FlutterSliderSizedBox(
      height: 1,
      width: 1,
      decoration: BoxDecoration(
        color: Colors.transparent,
      ),
    );

    final smallLine = FlutterSliderSizedBox(
      height: 30,
      width: 1,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
      ),
    );

    final handler = FlutterSliderHandler(
      child: Container(
        height: 44,
        width: 2,
        color: context.theme.colorScheme.background,
      ),
      decoration: const BoxDecoration(
        shape: BoxShape.rectangle,
      ),
    );

    const handlerAnimation = FlutterSliderHandlerAnimation(
      curve: Curves.elasticOut,
      reverseCurve: null,
      duration: Duration(milliseconds: 700),
      scale: 1.4,
    );

    return Row(
      children: [
        Expanded(
          child: FlutterSlider(
            min: 0,
            max: 750,
            rtl: true,
            values: const [0, 250, 500, 750],
            handlerHeight: 44,
            handlerWidth: 2,
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(4),
                topLeft: Radius.circular(4),
              ),
            ),
            handler: handler,
            handlerAnimation: handlerAnimation,
            hatchMark: FlutterSliderHatchMark(
              labels: [
                _buildLabelAndHatchMark('-250', 33.3, rtl: true),
                _buildLabelAndHatchMark('-500', 66.6, rtl: true),
                _buildLabelAndHatchMark('-750', 100,
                    rtl: true, showMark: false),
              ],
              bigLine: bigLine,
              smallLine: smallLine,
            ),
            trackBar: FlutterSliderTrackBar(
              activeTrackBarHeight: 30,
              inactiveTrackBarHeight: 30,
              activeTrackBar: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(4),
                  topLeft: Radius.circular(4),
                ),
                color: context.theme.colorScheme.background,
              ),
              inactiveTrackBar: const BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(4),
                  topLeft: Radius.circular(4),
                ),
                color: Colors.white,
              ),
            ),
            onDragging: (handlerIndex, lowerValue, upperValue) {
              // _lowerValue = lowerValue;
              // _upperValue = upperValue;
              // setState(() {});
            },
            tooltip: FlutterSliderTooltip(
              alwaysShowTooltip: true,
              custom: (value) {
                value = -value;

                return FractionalTranslation(
                  translation: value < -375
                      ? const Offset(0.5, 0)
                      : const Offset(-0.5, 0),
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: 4,
                      right: 4,
                    ),
                    child: Text(value < 0 ? value.toString() : ''),
                  ),
                );
              },
            ),
          ),
        ),
        DefaultTextStyle(
          style: context.theme.textTheme.bodyLarge!.copyWith(
            fontWeight: FontWeight.bold,
          ),
          child: Column(
            children: [
              const Text('250'),
              Container(
                height: 34,
                width: 50,
                color: context.theme.appColors.primarySwatch.shade900,
                child: const GameTypeIcon(
                  gameType: GameType.blitz,
                ),
              ),
              const Text('you'),
            ],
          ),
        ),
        Expanded(
          child: FlutterSlider(
            max: 750,
            min: 0,
            values: const [0, 250, 500, 750],
            handlerHeight: 44,
            handlerWidth: 2,
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.only(
                bottomRight: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
            ),
            handler: handler,
            handlerAnimation: handlerAnimation,
            hatchMark: FlutterSliderHatchMark(
              labels: [
                _buildLabelAndHatchMark('+250', 33.3),
                _buildLabelAndHatchMark('+500', 66.6),
                _buildLabelAndHatchMark('+750', 100, showMark: false),
              ],
            ),
            trackBar: FlutterSliderTrackBar(
              activeTrackBarHeight: 30,
              inactiveTrackBarHeight: 30,
              activeTrackBar: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  bottomRight: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
                color: context.theme.colorScheme.background,
              ),
              inactiveTrackBar: const BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomRight: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
                color: Colors.white,
              ),
            ),
            onDragging: (handlerIndex, lowerValue, upperValue) {
              // _lowerValue = lowerValue;
              // _upperValue = upperValue;
              // setState(() {});
            },
            tooltip: FlutterSliderTooltip(
              alwaysShowTooltip: true,
              custom: (value) {
                return FractionalTranslation(
                  translation: value > 375
                      ? const Offset(-0.5, 0)
                      : const Offset(0.5, 0),
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: 4,
                      right: 4,
                    ),
                    child: Text(value > 0 ? value.toString() : ''),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

FlutterSliderHatchMarkLabel _buildLabelAndHatchMark(
  String text,
  double percent, {
  bool rtl = false,
  bool showMark = true,
}) {
  final children = [
    DefaultTextStyle(
      style: const TextStyle(
        color: Colors.grey,
      ),
      child: Text(text),
    ),
    const SizedBox(
      width: 4,
    ),
    if (showMark)
      Container(
        height: 30,
        width: 1,
        color: Colors.grey.shade300,
      ),
  ];

  return FlutterSliderHatchMarkLabel(
    label: FractionalTranslation(
      translation: rtl ? const Offset(0.5, 0) : const Offset(-0.5, 0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: rtl ? children.reversed.toList() : children,
      ),
    ),
    percent: percent,
  );
}
