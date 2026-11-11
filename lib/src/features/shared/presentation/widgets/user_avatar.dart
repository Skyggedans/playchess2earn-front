import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/shared/presentation/widgets/tile_avatar.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Renders the user's real avatar image when [avatarUrl] is available
/// (e.g. the picture coming from a Google sign-in), falling back to the
/// bundled [_AvatarPlaceholder] when it is missing or fails to load.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.avatarUrl,
    this.nickname,
    this.size = 24,
    this.theme,
  });

  final String? avatarUrl;

  /// Whose avatar it is, when the host knows. Somebody with no picture then
  /// gets the piece their name picks ([TileAvatar]) instead of the one mark
  /// every pictureless player used to share — a chat or a standings table was
  /// a column of the same face (EG-733).
  final String? nickname;
  final double size;
  final SvgTheme? theme;

  @override
  Widget build(BuildContext context) {
    final url = avatarUrl;
    final name = nickname;

    if ((url == null || url.isEmpty) && name != null && name.isNotEmpty) {
      return TileAvatar(name: name, size: size);
    }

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
