import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AvatarIcon extends StatelessWidget {
  const AvatarIcon({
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
        'svg/playr.svg', //temp, to fix exception of missing file
        theme: theme,
      ),
    );
  }
}
