import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The one place the coach says what is left to ask (EG-806): how many
/// questions remain on the round, or — none left — that it needs a credit,
/// with the offer to spend one where [onUnlock] gives it (EG-807).
///
/// Locked and never unlocked, the offer is the unlock; unlocked with every
/// question used, it is ten more; with no credit at all, it is the packs.
class CoachAllowanceLine extends StatelessWidget {
  const CoachAllowanceLine({
    super.key,
    required this._remaining,
    required this._isLocked,
    this._isUnlocked = false,
    this._creditBalance = 0,
    this._questionsPerCredit = 10,
    this._isSpending = false,
    this._onUnlock,
  });

  /// What the server last said is left; null until it has said.
  final int? _remaining;
  final bool _isLocked;
  final bool _isUnlocked;
  final int _creditBalance;
  final int _questionsPerCredit;
  final bool _isSpending;

  /// Spends a credit on the round, or opens the packs with none — null while
  /// there is no way to get more questions.
  final VoidCallback? _onUnlock;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis.coach;

    if (_isLocked) {
      final action = switch ((_creditBalance > 0, _isUnlocked)) {
        (false, _) => l10n.buyCredits,
        (true, false) => l10n.unlock,
        (true, true) => l10n.moreQuestions(n: _questionsPerCredit),
      };

      return Row(
        key: const ValueKey('coach-quota'),
        spacing: 10,
        children: [
          const Icon(Icons.lock_outline, size: 16, color: Palette.caution),
          Expanded(
            child: Text(
              _isUnlocked ? l10n.questionsExhausted : l10n.locked,
              style: AppText.caption.copyWith(color: Palette.caution),
            ),
          ),
          if (_onUnlock case final onUnlock?)
            GhostButton(
              key: E2eKeys.coachUnlock,
              onPressed: _isSpending ? null : onUnlock,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(action),
            ),
        ],
      );
    }

    if (_remaining case final remaining?) {
      return Text(
        l10n.questionsLeft(n: remaining),
        key: const ValueKey('coach-questions-left'),
        style: AppText.captionFaint,
      );
    }

    return const SizedBox.shrink();
  }
}
