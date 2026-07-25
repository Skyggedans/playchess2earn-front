import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The wizard header: brand wordmark, a segmented progress bar and a "Skip
/// setup" shortcut that fast-forwards to the final step (mockup `OnbHead`).
class OnbHead extends StatelessWidget {
  const OnbHead({
    super.key,
    required this.step,
    required this.total,
    required this.showSkip,
    required this.onSkip,
  });

  final int step;
  final int total;
  final bool showSkip;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.shell;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Row(
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: t.brandLead),
                TextSpan(
                  text: t.brandAccent,
                  style: const TextStyle(color: Palette.yellow),
                ),
                TextSpan(text: t.brandTail),
              ],
            ),
            style: AppText.brand,
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: .end,
            children: [
              Row(
                mainAxisSize: .min,
                children: List.generate(
                  total,
                  (i) => Container(
                    width: 22,
                    height: 4,
                    margin: const EdgeInsets.only(left: 4),
                    decoration: BoxDecoration(
                      color: i <= step ? Palette.yellow : Palette.line,
                      borderRadius: const BorderRadius.all(Radius.circular(2)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                t.stepOf(n: step + 1, total: total),
                style: AppText.statusLabel,
              ),
            ],
          ),
          const SizedBox(width: 16),
          Opacity(
            opacity: showSkip ? 1 : 0,
            child: TextButton(
              onPressed: showSkip ? onSkip : null,
              child: Text(t.skip, style: AppText.captionMedium),
            ),
          ),
        ],
      ),
    );
  }
}
