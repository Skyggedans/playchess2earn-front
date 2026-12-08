import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/providers.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_unlock_panel.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/coach_text.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/coach_thread.dart';

/// The first row of the review (EG-806): the AI recap of the round, folded
/// away on request, and the way into the thread about the whole game, which
/// opens here, above the moves.
class ReviewSummary extends HookConsumerWidget {
  const ReviewSummary({
    super.key,
    required this._gameId,
    required this._round,
    required this._moves,
    required this._onSeek,
    required this._isThreadOpen,
    required this._onToggleThread,
    this._onSignIn,
    this._onUnlock,
  });

  final String _gameId;
  final int _round;
  final List<MoveAnalysis> _moves;
  final ValueChanged<int> _onSeek;

  /// Whether the thread about the whole game is the one open.
  final bool _isThreadOpen;
  final VoidCallback _onToggleThread;
  final VoidCallback? _onSignIn;
  final VoidCallback? _onUnlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.analysis.coach;
    final isExpanded = useState(true);
    // Read through the translations, so a change of language rebuilds the
    // recap in the new one.
    // The player's chosen language, watched so a change asks in the new one:
    // the bare code the back accepts (`zh`, `pt`), even before that
    // language's translation lands (EG-804).
    final lang = ref.watch(appLanguageProvider).code;
    final provider = gameNarrativeFeedProvider(_gameId, _round, lang);
    final narrative = ref.watch(provider);

    void retry() => ref.invalidate(provider);

    final recap = narrative.value;
    final recapText = recap?.status == .ready ? recap?.text : null;

    final body = switch (narrative) {
      AsyncData(:final value) when value.status == .pending => CoachStatusLine(
        text: l10n.recapPending,
        isBusy: true,
      ),
      // Paid since EG-807. An earlier round of a series still being played
      // waits for the series to end; otherwise the unlock takes the recap's
      // place — sign in, unlock for a credit, or buy credits.
      AsyncData(:final value)
          when value.status == .locked && value.reason == .gameNotFinished =>
        CoachStatusLine(
          key: const ValueKey('coach-recap-game-not-finished'),
          text: l10n.recapGameNotFinished,
        ),
      AsyncData(:final value) when value.status == .locked =>
        AnalysisUnlockPanel(
          gameId: _gameId,
          round: _round,
          onSignIn: _onSignIn,
        ),
      AsyncData(:final value)
          when value.status == .ready && (value.text?.isNotEmpty ?? false) =>
        CoachText(
          key: const ValueKey('coach-recap-text'),
          text: value.text!,
          moves: _moves,
          onSeek: _onSeek,
        ),
      AsyncData() ||
      AsyncError() => CoachStatusLine(text: l10n.recapFailed, onRetry: retry),
      _ => CoachStatusLine(text: l10n.recapLoading, isBusy: true),
    };

    return Container(
      key: E2eKeys.reviewSummary,
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 6,
            children: [
              const Icon(Icons.auto_awesome, size: 14, color: Palette.yellow),
              Expanded(
                child: Text(l10n.summaryTitle, style: AppText.captionStrong),
              ),
              if (recapText != null && recapText.isNotEmpty)
                CoachReadAloudButton(
                  answer: recapText,
                  buttonKey: E2eKeys.coachRecapReadAloud,
                ),
              IconButton(
                key: const ValueKey('coach-recap-toggle'),
                icon: Icon(
                  isExpanded.value ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                ),
                color: Palette.inkDim,
                visualDensity: .compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                tooltip: isExpanded.value ? l10n.recapHide : l10n.recapShow,
                onPressed: () => isExpanded.value = !isExpanded.value,
              ),
            ],
          ),
          if (isExpanded.value) ...[
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: body,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _AskGameButton(
                isOpen: _isThreadOpen,
                onTap: _onToggleThread,
              ),
            ),
            if (_isThreadOpen)
              CoachThread(
                gameId: _gameId,
                round: _round,
                moves: _moves,
                onSeek: _onSeek,
                prompts: [
                  l10n.prompts.walkMistakes,
                  l10n.prompts.whereLost,
                  l10n.prompts.bestPlay,
                  l10n.prompts.biggestBlunder,
                ],
                hint: l10n.inputHint,
                onSignIn: _onSignIn,
                onUnlock: _onUnlock,
              ),
          ],
        ],
      ),
    );
  }
}

class _AskGameButton extends StatelessWidget {
  const _AskGameButton({required this._isOpen, required this._onTap});

  final bool _isOpen;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis.coach;

    return TextButton.icon(
      key: E2eKeys.coachAskGame,
      onPressed: _onTap,
      style: TextButton.styleFrom(
        foregroundColor: Palette.yellow,
        visualDensity: .compact,
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      icon: Icon(_isOpen ? Icons.expand_less : Icons.forum_outlined, size: 16),
      label: Text(
        l10n.askGame,
        style: AppText.captionStrong.copyWith(color: Palette.yellow),
      ),
    );
  }
}
