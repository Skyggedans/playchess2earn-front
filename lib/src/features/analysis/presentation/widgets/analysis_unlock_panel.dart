import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/application/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';

/// The paid AI analysis of one finished round (EG-807), self-contained: where
/// the player stands on it and the one thing they can do about it.
///
/// Locked, it offers the unlock for a credit — or the credit packs when they
/// have none. Unlocked, it says how many coach questions are left and, once
/// none are, offers more for a credit. A guest is asked to sign in, through
/// [onSignIn] where the caller can take them there.
///
/// Built to sit in whatever slot the analysis view gives it — the recap's
/// place while it is locked, the coach's while it is out of questions.
class AnalysisUnlockPanel extends ConsumerWidget {
  const AnalysisUnlockPanel({
    super.key,
    required this.gameId,
    required this.round,
    this.onSignIn,
  });

  final String gameId;
  final int round;

  /// Takes a guest to sign in; null where the caller cannot.
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.analysis.unlock;
    final isSignedIn = ref.watch(currentUserProvider).value != null;

    if (!isSignedIn) {
      return _Frame(
        child: _Line(
          text: t.signIn,
          action: onSignIn == null
              ? null
              : TextButton(onPressed: onSignIn, child: Text(t.signInAction)),
        ),
      );
    }

    final provider = analysisUnlockControllerProvider(gameId, round);
    final view = ref.watch(provider);

    return _Frame(
      child: switch (view) {
        AsyncData(:final value) => _UnlockBody(
          gameId: gameId,
          round: round,
          view: value,
        ),
        AsyncError() => _Line(
          text: t.loadFailed,
          color: Palette.caution,
          action: TextButton(
            onPressed: () => ref.invalidate(provider),
            child: Text(t.retry),
          ),
        ),
        _ => const _Line(isBusy: true),
      },
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this._child});

  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: E2eKeys.analysisUnlock,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: _child,
    );
  }
}

class _UnlockBody extends ConsumerWidget {
  const _UnlockBody({
    required this._gameId,
    required this._round,
    required this._view,
  });

  final String _gameId;
  final int _round;
  final AnalysisUnlockView _view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.analysis.unlock;
    final unlock = _view.unlock;
    final provider = analysisUnlockControllerProvider(_gameId, _round);
    final hasCredit = unlock.creditBalance > 0;

    Future<void> spend() => ref.read(provider.notifier).spend();

    Future<void> buyCredits() async {
      await showAnalysisCreditPacks(context);

      // The credits may have changed while the packs were open.
      ref.invalidate(provider);
    }

    final isCreditNeeded = !unlock.isUnlocked || unlock.areQuestionsExhausted;

    final spendLabel = unlock.isUnlocked
        ? t.moreQuestions(n: unlock.questionsPerCredit)
        : t.unlock;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      spacing: 10,
      children: [
        Row(
          spacing: 8,
          children: [
            const Icon(Icons.auto_awesome, size: 14, color: Palette.yellow),
            Expanded(child: Text(t.title, style: AppText.captionStrong)),
            Text(
              t.youHave(n: unlock.creditBalance),
              key: const ValueKey('analysis-unlock-credits'),
              style: AppText.captionFaint,
            ),
          ],
        ),
        if (!unlock.isUnlocked)
          Text(
            t.pitch(n: unlock.questionsPerCredit),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          )
        else
          Text(
            t.questionsLeft(n: unlock.questionsLeft),
            key: const ValueKey('analysis-unlock-questions-left'),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
        if (isCreditNeeded)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (hasCredit)
                GoldButton(
                  key: E2eKeys.analysisUnlockSpend,
                  onPressed: _view.isSpending ? null : spend,
                  isBusy: _view.isSpending,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 9,
                  ),
                  child: Text(spendLabel),
                )
              else
                GoldButton(
                  key: E2eKeys.analysisUnlockBuy,
                  onPressed: buyCredits,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 9,
                  ),
                  child: Text(t.buyCredits),
                ),
            ],
          ),
        if (_view.refusal case final refusal?)
          _Line(
            key: const ValueKey('analysis-unlock-refusal'),
            text: _refusalText(context, refusal),
            color: Palette.caution,
            action: refusal == .noCredits && hasCredit
                ? TextButton(onPressed: buyCredits, child: Text(t.buyCredits))
                : null,
          ),
      ],
    );
  }
}

String _refusalText(BuildContext context, AnalysisUnlockRefusal refusal) {
  final t = context.t.analysis.unlock;

  return switch (refusal) {
    .noCredits => t.noCredits,
    .signedOut => t.signIn,
    .notFound => t.notFound,
    .gameNotFinished => t.gameNotFinished,
    .analysisNotReady => t.analysisNotReady,
    .unavailable => t.unavailable,
    .failed => t.failed,
  };
}

/// One line of the panel: a spinner while it loads, or a sentence with the
/// action that helps.
class _Line extends StatelessWidget {
  const _Line({
    super.key,
    this._text,
    this._color = Palette.inkDim,
    this._action,
    this._isBusy = false,
  });

  final String? _text;
  final Color _color;
  final Widget? _action;
  final bool _isBusy;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        if (_isBusy)
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        Expanded(
          child: Text(
            _text ?? '',
            style: AppText.caption.copyWith(color: _color),
          ),
        ),
        ?_action,
      ],
    );
  }
}
