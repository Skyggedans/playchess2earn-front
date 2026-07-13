import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The rounded icon tile that heads the stateful auth screens (mockup
/// `.state-ic`) — e.g. the mail glyph on "check your inbox".
class AuthStateIcon extends StatelessWidget {
  const AuthStateIcon({super.key, required this.icon, this.isDanger = false});

  final IconData icon;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final accent = isDanger ? Palette.red : Palette.yellow;

    return Container(
      width: 54,
      height: 54,
      margin: const EdgeInsets.only(bottom: 18),
      alignment: .center,
      decoration: BoxDecoration(
        color: isDanger ? Palette.red.withValues(alpha: .07) : Palette.navy3,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        border: Border.all(
          color: isDanger
              ? Palette.red.withValues(alpha: .35)
              : Palette.lineStrong,
        ),
      ),
      child: Icon(icon, size: 24, color: accent),
    );
  }
}
