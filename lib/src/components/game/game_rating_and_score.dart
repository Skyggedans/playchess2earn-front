import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class GameRatingAndScore extends StatelessWidget {
  const GameRatingAndScore({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Spacer8(),
        Container(
          height: 40,
          width: 40,
          decoration: BoxDecoration(
            color: context.backgroundColor,
            shape: BoxShape.circle,
          ),
          child: Align(
            child: GameRatingIcon(
              gameRating: GameRating.rated,
              color: context.primaryColor,
              size: 26,
            ),
          ),
        ),
        const Spacer6(),
        Container(
          height: 20,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: ShapeDecoration(
            color: context.backgroundColor,
            shape: const StadiumBorder(),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '0',
                style: context.labelSmallTextStyle!.copyWith(
                  color: context.appColors.okColor,
                  decoration: TextDecoration.underline,
                ),
              ),
              const Text(' - '),
              Text(
                '0',
                style: context.labelSmallTextStyle!.copyWith(
                  color: context.appColors.okColor,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
