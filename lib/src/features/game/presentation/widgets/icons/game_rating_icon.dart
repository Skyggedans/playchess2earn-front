import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_rating.dart';

class GameRatingIcon extends StatelessWidget {
  const GameRatingIcon({
    super.key,
    required this._rating,
    this._color,
    this._size = 20,
  });

  final GameRating _rating;
  final Color? _color;
  final double? _size;

  @override
  Widget build(BuildContext context) {
    final fileName = switch (_rating) {
      .casual => 'casual.svg',
      .rated => 'rated.svg',
    };

    return SvgPicture.asset(
      'assets/svg/$fileName',
      height: _size,
      width: _size,
      colorFilter: ColorFilter.mode(
        _color ?? context.iconTheme.color ?? context.colorSchemePrimary,
        .srcIn,
      ),
    );
  }
}
