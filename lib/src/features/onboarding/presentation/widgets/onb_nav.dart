import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';

/// The wizard footer (mockup `OnbNav`): a ghost Back on the left, a gold Continue
/// on the right. Either side collapses to a 132px spacer when its callback is
/// null, so the Continue button stays pinned right even on the first step.
class OnbNav extends StatelessWidget {
  const OnbNav({
    super.key,
    this.onBack,
    this.onNext,
    this.isNextEnabled = true,
  });

  static const double _minButtonWidth = 132;

  final VoidCallback? onBack;
  final VoidCallback? onNext;
  final bool isNextEnabled;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.shell;

    return Row(
      mainAxisAlignment: .spaceBetween,
      children: [
        if (onBack case final onBack?)
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _minButtonWidth),
            child: GhostButton(onPressed: onBack, child: Text(t.back)),
          )
        else
          const SizedBox(width: _minButtonWidth),
        if (onNext case final onNext?)
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _minButtonWidth),
            child: GoldButton(
              onPressed: isNextEnabled ? onNext : null,
              child: Text(t.kContinue),
            ),
          )
        else
          const SizedBox(width: _minButtonWidth),
      ],
    );
  }
}
