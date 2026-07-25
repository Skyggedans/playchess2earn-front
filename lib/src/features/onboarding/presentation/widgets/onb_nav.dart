import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';

/// The wizard footer: a ghost Back on the left, a gold Continue on the right.
/// Either side collapses to empty space when its callback is null (mockup
/// `OnbNav`).
class OnbNav extends StatelessWidget {
  const OnbNav({
    super.key,
    this.onBack,
    this.onNext,
    this.isNextEnabled = true,
  });

  final VoidCallback? onBack;
  final VoidCallback? onNext;
  final bool isNextEnabled;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.shell;

    return Row(
      mainAxisAlignment: .spaceBetween,
      children: [
        if (onBack != null)
          OutlinedButton(onPressed: onBack, child: Text(t.back))
        else
          const SizedBox.shrink(),
        if (onNext != null)
          FilledButton(
            onPressed: isNextEnabled ? onNext : null,
            child: Text(t.kContinue),
          )
        else
          const SizedBox.shrink(),
      ],
    );
  }
}
