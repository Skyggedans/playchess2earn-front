import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.theme,
  });

  final SvgTheme? theme;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      width: 24,
      child: SvgPicture.asset(
        'assets/svg/avatar.svg',
        theme: theme,
      ),
    );
  }
}
