import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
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
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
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
                style: context.bodyMediumTextStyle!.copyWith(
                  color: context.appColors.okColor,
                ),
              ),
              const Text(' - '),
              Text(
                '0',
                style: context.bodyMediumTextStyle!.copyWith(
                  color: context.appColors.okColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
