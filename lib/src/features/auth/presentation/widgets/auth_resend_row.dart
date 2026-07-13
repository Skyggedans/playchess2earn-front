import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// A "Resend email" button with a cooldown (mockup `ResendRow`): disabled with a
/// live countdown until it hits zero, then re-enabled. The [label], [hint] and
/// [countdownLabel] are supplied by the caller so each flow (password reset,
/// e-mail verification) keeps its own copy.
class AuthResendRow extends HookWidget {
  const AuthResendRow({
    super.key,
    required this.onResend,
    required this.label,
    required this.hint,
    required this.countdownLabel,
    this.seconds = 42,
  });

  final Future<void> Function() onResend;
  final String label;
  final String hint;
  final String Function(String time) countdownLabel;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final remaining = useState(seconds);

    useEffect(() {
      final timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (remaining.value > 0) remaining.value--;
      });

      return timer.cancel;
    }, const []);

    final left = remaining.value;

    final note = left > 0
        ? countdownLabel(
            '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}',
          )
        : hint;

    return Row(
      children: [
        GhostButton(
          onPressed: left > 0
              ? null
              : () async {
                  await onResend();
                  remaining.value = seconds;
                },
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: Text(label),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            note,
            style: AppText.caption.copyWith(
              fontSize: 12.5,
              color: Palette.inkFaint,
            ),
          ),
        ),
      ],
    );
  }
}
