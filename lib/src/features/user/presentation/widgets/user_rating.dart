import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Rating pill: gold figure on a translucent gold stadium.
class UserRating extends StatelessWidget {
  const UserRating({super.key, required this.rating});

  final int rating;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const ShapeDecoration(
        color: Palette.yellowFill16,
        shape: StadiumBorder(),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      child: Text(rating.toString(), style: AppText.pill),
    );
  }
}
