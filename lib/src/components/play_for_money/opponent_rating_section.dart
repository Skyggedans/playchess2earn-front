import 'package:dot_cast/dot_cast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_xlider/flutter_xlider.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class OpponentRatingSection extends ConsumerWidget {
  const OpponentRatingSection({
    // ignore: unused_element
    super.key,
    required this.game,
    required this.onGameUpdated,
  });

  final Game game;
  final void Function(Game) onGameUpdated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(authControllerProvider);

    return Container(
      color: context.appColors.primarySwatch.shade700,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.opponentRatingCard_title,
            style: context.titleMediumTextStyle,
          ),
          _RatingRangeSlider(
            rating: authUserAsync.hasValue && authUserAsync.value != null
                ? authUserAsync.requireValue!.rating ?? 0
                : 0,
            onChanged: (ratings) {
              onGameUpdated(game.copyWith(
                opponentRatingRangeMin: ratings.$1,
                opponentRatingRangeMax: ratings.$2,
              ));
            },
          ),
          Text(
            context.l10n.opponentRatingCard_selectChessColor,
            style: context.titleMediumTextStyle,
          ),
          const SizedBox(
            height: 10,
          ),
          GameSideButtonBar(
            gameSideSelection: game.side,
            onChanged: (gameSide) {
              onGameUpdated(game.copyWith(
                side: gameSide,
              ));
            },
          ),
        ],
      ),
    );
  }
}

class _RatingRangeSlider extends HookWidget {
  const _RatingRangeSlider({
    super.key,
    required this.rating,
    required this.onChanged,
  });

  final void Function((int, int) ratingRange) onChanged;
  final int rating;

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

  @override
  Widget build(BuildContext context) {
    final left = useState(0);
    final right = useState(0);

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
        color: context.backgroundColor,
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
            values: [left.value.toDouble()],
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
                color: context.backgroundColor,
              ),
              inactiveTrackBar: const BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(4),
                  topLeft: Radius.circular(4),
                ),
                color: Colors.white,
              ),
            ),
            onDragCompleted: (handlerIndex, lowerValue, upperValue) {
              left.value = cast<double>(lowerValue).truncate();
              onChanged((-left.value, right.value));
            },
            tooltip: FlutterSliderTooltip(
              alwaysShowTooltip: true,
              custom: (value) {
                final sliderValue = -(tryCast<int>(value) ?? 0);

                return FractionalTranslation(
                  translation: sliderValue < -375
                      ? const Offset(0.5, 0)
                      : const Offset(-0.5, 0),
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: 4,
                      right: 4,
                    ),
                    child: Text(sliderValue < 0 ? sliderValue.toString() : ''),
                  ),
                );
              },
            ),
          ),
        ),
        DefaultTextStyle(
          style: context.bodyLargeTextStyle!.copyWith(
            fontWeight: FontWeight.bold,
          ),
          child: Column(
            children: [
              Text(rating.toString()),
              Container(
                height: 34,
                width: 50,
                color: context.appColors.primarySwatch.shade900,
                child: const GameSpeedIcon(
                  gameSpeed: GameSpeed.blitz,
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
            values: [right.value.toDouble()],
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
                color: context.backgroundColor,
              ),
              inactiveTrackBar: const BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomRight: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
                color: Colors.white,
              ),
            ),
            onDragCompleted: (handlerIndex, lowerValue, upperValue) {
              right.value = cast<double>(lowerValue).truncate();
              onChanged((-left.value, right.value));
            },
            tooltip: FlutterSliderTooltip(
              alwaysShowTooltip: true,
              custom: (value) {
                final sliderValue = tryCast<int>(value) ?? 0;

                return FractionalTranslation(
                  translation: sliderValue > 375
                      ? const Offset(-0.5, 0)
                      : const Offset(0.5, 0),
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: 4,
                      right: 4,
                    ),
                    child: Text(sliderValue > 0 ? sliderValue.toString() : ''),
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
