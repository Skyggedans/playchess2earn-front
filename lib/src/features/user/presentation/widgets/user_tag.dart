import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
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
      spacing: 6,
      children: [
        UserAvatar(avatarUrl: user.avatarUrl, nickname: user.nickname),
        Text(
          user.nickname,
          style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
        ),
        UserRating(rating: user.rating ?? 1500),
      ],
    );
  }
}
