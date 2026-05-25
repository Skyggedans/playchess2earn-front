import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/features/shared/presentation/widgets/user_avatar.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/user_rating.dart';

class UserTag extends StatelessWidget {
  const UserTag({
    // ignore: unused_element
    super.key,
    required this.user,
  });

  final User user;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const UserAvatar(),
        const Spacer6(),
        Text(
          user.nickname,
          style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
        ),
        const Spacer6(),
        UserRating(rating: user.rating ?? 1500),
      ],
    );
  }
}
