import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The calm error banner (mockup `.banner`): a red-tinted card with an alert
/// icon, shown on wrong credentials or an invalid reset link — no shake.
class AuthBanner extends StatelessWidget {
  const AuthBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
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
            child: Text(
              message,
              style: AppText.body.copyWith(fontSize: 13, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}
