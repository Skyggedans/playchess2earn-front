import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_links.dart';

/// The calm error banner (mockup `.banner`): a red-tinted card with an alert
/// icon, shown on wrong credentials or an invalid reset link — no shake.
///
/// Some refusals have exactly one sensible next step — "sign in instead" for an
/// e-mail that is already registered, "send the link again" for an unconfirmed
/// address. Those get an [actionLabel]; the banner is where it belongs, because
/// a `TextFormField` error can only be a plain string.
class AuthBanner extends StatelessWidget {
  const AuthBanner({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final action = actionLabel;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.red.withValues(alpha: .09),
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.red.withValues(alpha: .32)),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          const Icon(Icons.error_outline, size: 16, color: Palette.red),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  message,
                  style: AppText.body.copyWith(fontSize: 13, height: 1.45),
                ),
                if (action != null && onAction != null) ...[
                  const SizedBox(height: 7),
                  AuthTextLink(label: action, fontSize: 13, onTap: onAction!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
