import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// An inline gold text link (mockup `.fld-link` / `.auth-foot a`), optionally
/// with a leading icon (e.g. the back arrow on "Back to sign in").
class AuthTextLink extends StatelessWidget {
  const AuthTextLink({
    super.key,
    required this.label,
    required this.onTap,
    this.leadingIcon,
    this.fontSize = 13.5,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? leadingIcon;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Row(
          mainAxisSize: .min,
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 15, color: Palette.yellow),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppText.bodyBold.copyWith(
                fontSize: fontSize,
                color: Palette.yellow,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The centred "prompt text + gold link" footer shared by the auth screens
/// (mockup `.auth-foot`), e.g. "Already have an account? Sign in".
class AuthFooter extends StatelessWidget {
  const AuthFooter({
    super.key,
    required this.text,
    required this.linkLabel,
    required this.onTap,
  });

  final String text;
  final String linkLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Wrap(
        alignment: .center,
        crossAxisAlignment: .center,
        spacing: 6,
        children: [
          Text(text, style: AppText.bodyDim.copyWith(fontSize: 13.5)),
          AuthTextLink(label: linkLabel, onTap: onTap),
        ],
      ),
    );
  }
}
