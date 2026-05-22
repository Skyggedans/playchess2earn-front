import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_rating.dart';

class GameRatingIcon extends StatelessWidget {
  const GameRatingIcon({
    super.key,
    required this.rating,
    this.color,
    this.size = 20,
  });

  final GameRating rating;
  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final fileName = switch (rating) {
      .casual => 'casual.svg',
      .rated => 'rated.svg',
    };

    return SvgPicture.asset(
      'assets/svg/$fileName',
      height: size,
      width: size,
      colorFilter: ColorFilter.mode(
        color ?? context.iconTheme.color ?? context.colorSchemePrimary,
        .srcIn,
      ),
    );
  }
}
