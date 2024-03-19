import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/user/user.dart';
import 'package:playchess2earn/src/entities/entities.dart';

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
          style: context.bodyMediumTextStyle!.copyWith(
            color: Colors.white,
          ),
        ),
        const Spacer6(),
        UserRating(
          rating: user.rating ?? 1500,
        ),
      ],
    );
  }
}
