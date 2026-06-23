import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Opens a user's public profile (`/@<nickname>`). The nickname is encoded so
/// names with spaces or symbols route correctly.
void openUserProfile(BuildContext context, String nickname) {
  if (nickname.isEmpty) return;

  context.go('/@${Uri.encodeComponent(nickname)}');
}

/// Wraps [child] so tapping it opens [nickname]'s profile, with a click cursor.
/// A no-op pass-through for empty or placeholder (`—`) nicknames.
class ProfileLink extends StatelessWidget {
  const ProfileLink({super.key, required this.nickname, required this.child});

  final String nickname;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (nickname.isEmpty || nickname == '—') return child;

    return GestureDetector(
      onTap: () => openUserProfile(context, nickname),
      behavior: .opaque,
      child: MouseRegion(cursor: SystemMouseCursors.click, child: child),
    );
  }
}
