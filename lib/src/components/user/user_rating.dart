import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class UserRating extends StatelessWidget {
  const UserRating({
    super.key,
    required this.rating,
  });

  final int rating;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: ShapeDecoration(
        color: context.appColors.primarySwatch.shade800,
        shape: const StadiumBorder(),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 2,
      ),
      child: Text(
        rating.toString(),
        style: context.labelSmallTextStyle!.copyWith(
          color: context.backgroundColor,
        ),
      ),
    );
  }
}
