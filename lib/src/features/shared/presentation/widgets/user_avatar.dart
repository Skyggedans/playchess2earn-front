import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Renders the user's real avatar image when [avatarUrl] is available
/// (e.g. the picture coming from a Google sign-in), falling back to the
/// bundled [_AvatarPlaceholder] when it is missing or fails to load.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.avatarUrl,
    this.size = 24,
    this.theme,
  });

  final String? avatarUrl;
  final double size;
  final SvgTheme? theme;

  @override
  Widget build(BuildContext context) {
    final url = avatarUrl;

    return SizedBox(
      height: size,
      width: size,
      child: url == null || url.isEmpty
          ? _AvatarPlaceholder(theme: theme)
          : ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: CachedNetworkImage(
                imageUrl: url,
                height: size,
                width: size,
                fit: .cover,
                placeholder: (context, url) => _AvatarPlaceholder(theme: theme),
                errorWidget: (context, url, error) =>
                    _AvatarPlaceholder(theme: theme),
              ),
            ),
    );
  }
}

class _AvatarPlaceholder extends StatelessWidget {
  const _AvatarPlaceholder({this._theme});

  final SvgTheme? _theme;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset('assets/svg/avatar.svg', theme: _theme);
  }
}
