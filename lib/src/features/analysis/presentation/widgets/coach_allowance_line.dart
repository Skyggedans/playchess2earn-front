import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The one place the coach says what is left to ask (EG-806): how many
/// questions remain, or — none left — that the review is locked, with the
/// offer to unlock it where [onUnlock] gives one.
///
/// Every thread shows this line and nothing else about the allowance, so a
/// change to what a question costs (EG-807: a review bought per game) changes
/// this widget alone.
class CoachAllowanceLine extends StatelessWidget {
  const CoachAllowanceLine({
    super.key,
    required this._remaining,
    required this._isLocked,
    this._onUnlock,
  });

  /// What the server last said is left; null until it has said.
  final int? _remaining;
  final bool _isLocked;

  /// Opens more questions — null while there is no way to get them.
  final VoidCallback? _onUnlock;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis.coach;

    if (_isLocked) {
      return Row(
        key: const ValueKey('coach-quota'),
        spacing: 10,
        children: [
          const Icon(Icons.lock_outline, size: 16, color: Palette.caution),
          Expanded(
            child: Text(
              l10n.quotaExceeded,
              style: AppText.caption.copyWith(color: Palette.caution),
            ),
          ),
          if (_onUnlock case final onUnlock?)
            GhostButton(
              key: E2eKeys.coachUnlock,
              onPressed: onUnlock,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(l10n.unlock),
            ),
        ],
      );
    }

    if (_remaining case final remaining?) {
      return Text(
        l10n.freeLeft(n: remaining),
        key: const ValueKey('coach-free-left'),
        style: AppText.captionFaint,
      );
    }

    return const SizedBox.shrink();
  }
}
