import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/providers.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/application/coach_chat.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/usecases/ask_coach_use_case.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_card.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/coach_text.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// The Coach card of a finished round (EG-795): the AI recap of it on top,
/// and under it a conversation with the coach about the game — for anyone
/// signed in; a spectator reads the recap either way.
///
/// The moves of the game the coach names are links that take the board to
/// them through [onSeek].
class CoachCard extends ConsumerWidget {
  const CoachCard({
    super.key,
    required this.gameId,
    required this.round,
    required this.moves,
    required this.onSeek,
    this.onSignIn,
  });

  final String gameId;
  final int round;

  /// The game's moves, for the coach's text to link — empty while the
  /// analysis is not in, and the text is then plain.
  final List<MoveAnalysis> moves;
  final ValueChanged<int> onSeek;

  /// Takes a signed-out viewer to sign in — null where the caller cannot, and
  /// the card then only says that asking needs it.
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.analysis.coach;
    // The player's language, watched, so a change of it rebuilds the card and
    // asks in the new one — the bare code the back is asked in (`zh`, `pt`),
    // and the player's choice even before its translation lands (EG-804).
    final lang = ref.watch(appLanguageProvider).code;

    return AnalysisCard(
      key: E2eKeys.coachCard,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 8,
            children: [
              const Icon(
                Icons.school_outlined,
                size: 16,
                color: Palette.yellow,
              ),
              Text(l10n.title, style: AppText.captionStrong),
              Expanded(
                child: Text(
                  l10n.subtitle,
                  textAlign: .end,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: AppText.captionFaint,
                ),
              ),
            ],
          ),
          _Recap(
            gameId: gameId,
            round: round,
            lang: lang,
            moves: moves,
            onSeek: onSeek,
          ),
          Container(height: 1, color: Palette.line),
          _Conversation(
            gameId: gameId,
            round: round,
            moves: moves,
            onSeek: onSeek,
          ),
          _Ask(gameId: gameId, round: round, lang: lang, onSignIn: onSignIn),
        ],
      ),
    );
  }
}

/// The AI recap of the round, folded away on request.
class _Recap extends HookConsumerWidget {
  const _Recap({
    required this._gameId,
    required this._round,
    required this._lang,
    required this._moves,
    required this._onSeek,
  });

  final String _gameId;
  final int _round;
  final String _lang;
  final List<MoveAnalysis> _moves;
  final ValueChanged<int> _onSeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.analysis.coach;
    final isExpanded = useState(true);
    final provider = gameNarrativeFeedProvider(_gameId, _round, _lang);
    final narrative = ref.watch(provider);

    void retry() => ref.invalidate(provider);

    final body = switch (narrative) {
      AsyncData(:final value) when value.status == .pending => _Status(
        text: l10n.recapPending,
        isBusy: true,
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
      AsyncError() => _Status(text: l10n.recapFailed, onRetry: retry),
      _ => _Status(text: l10n.recapLoading, isBusy: true),
    };

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 6,
          children: [
            const Icon(Icons.auto_awesome, size: 14, color: Palette.yellow),
            Expanded(
              child: Text(
                l10n.recapTitle,
                style: AppText.captionStrong.copyWith(color: Palette.inkDim),
              ),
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
        if (isExpanded.value) body,
      ],
    );
  }
}

/// A line saying where the recap or the coach stands, with a spinner while
/// something is coming and a retry where asking again can help.
class _Status extends StatelessWidget {
  const _Status({
    super.key,
    required this._text,
    this._isBusy = false,
    this._onRetry,
    this._color = Palette.inkDim,
  });

  final String _text;
  final bool _isBusy;
  final VoidCallback? _onRetry;
  final Color _color;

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
          child: Text(_text, style: AppText.caption.copyWith(color: _color)),
        ),
        if (_onRetry case final onRetry?)
          TextButton(
            onPressed: onRetry,
            child: Text(context.t.analysis.coach.retry),
          ),
      ],
    );
  }
}

/// What has been said to the coach and what it answered, the answer being
/// written growing at the bottom.
class _Conversation extends ConsumerWidget {
  const _Conversation({
    required this._gameId,
    required this._round,
    required this._moves,
    required this._onSeek,
  });

  static const _maxHeight = 360.0;

  final String _gameId;
  final int _round;
  final List<MoveAnalysis> _moves;
  final ValueChanged<int> _onSeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chat = ref.watch(coachChatProvider(_gameId, _round));

    if (chat.turns.isEmpty && !chat.isAsking) return const SizedBox.shrink();

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: _maxHeight),
      // Reversed, so the newest line — the answer being written — stays in
      // view as it grows.
      child: SingleChildScrollView(
        reverse: true,
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 8,
          children: [
            for (final turn in chat.turns)
              _Bubble(
                isUser: turn.role == .user,
                text: turn.text,
                moves: _moves,
                onSeek: _onSeek,
              ),
            if (chat.answer case final answer?)
              _Bubble(
                key: const ValueKey('coach-answer-streaming'),
                isUser: false,
                text: answer,
                isWriting: true,
                moves: _moves,
                onSeek: _onSeek,
              ),
          ],
        ),
      ),
    );
  }
}

/// One line of the conversation: the player's on the right, the coach's on
/// the left.
class _Bubble extends StatelessWidget {
  const _Bubble({
    super.key,
    required this._isUser,
    required this._text,
    required this._moves,
    required this._onSeek,
    this._isWriting = false,
  });

  final bool _isUser;
  final String _text;
  final List<MoveAnalysis> _moves;
  final ValueChanged<int> _onSeek;
  final bool _isWriting;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis.coach;

    return Padding(
      padding: EdgeInsets.only(left: _isUser ? 32 : 0, right: _isUser ? 0 : 24),
      child: Align(
        alignment: _isUser ? .centerRight : .centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: _isUser ? Palette.yellowFill12 : Palette.navy3,
            border: Border.all(
              color: _isUser ? Palette.yellowFill20 : Palette.line,
            ),
            borderRadius: AppRadii.brMd,
          ),
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            spacing: 4,
            children: [
              Text(
                _isUser ? l10n.you : l10n.coachName,
                style: AppText.label.copyWith(fontSize: 10),
              ),
              if (_isUser)
                Text(
                  _text,
                  style: AppText.body.copyWith(fontSize: 13.5, height: 1.45),
                )
              else if (_text.isEmpty && _isWriting)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                CoachText(text: _text, moves: _moves, onSeek: _onSeek),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where a question is asked: the quick prompts, the field and the free
/// questions left — or why none can be asked now.
class _Ask extends HookConsumerWidget {
  const _Ask({
    required this._gameId,
    required this._round,
    required this._lang,
    this._onSignIn,
  });

  final String _gameId;
  final int _round;
  final String _lang;
  final VoidCallback? _onSignIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.analysis.coach;
    final controller = useTextEditingController();
    final isSignedIn = ref.watch(currentUserProvider).value != null;
    final chat = ref.watch(coachChatProvider(_gameId, _round));

    if (!isSignedIn || chat.issue == .signedOut) {
      return _SignInPrompt(onSignIn: _onSignIn);
    }

    Future<void> ask(String question) async {
      if (question.trim().isEmpty) return;

      controller.clear();

      final isAnswered = await ref
          .read(coachChatProvider(_gameId, _round).notifier)
          .ask(question, lang: _lang);

      // Unanswered, the question is handed back to ask again — unless the
      // player has started typing another meanwhile.
      if (!isAnswered && context.mounted && controller.text.isEmpty) {
        controller.text = question.trim();
      }
    }

    final issue = chat.issue;

    final notice = switch (issue) {
      .refused => l10n.refused,
      .failed => l10n.failed,
      .notFound => l10n.notFound,
      .gameNotFinished => l10n.gameNotFinished,
      .analysisNotReady => l10n.analysisNotReady,
      .unavailable => l10n.unavailable,
      .signedOut || .quotaExceeded || null => null,
    };

    final remaining = chat.remainingFreeQuestions;

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 10,
      children: [
        if (notice != null)
          _Status(
            key: const ValueKey('coach-notice'),
            text: notice,
            color: issue == .refused ? Palette.inkDim : Palette.caution,
          ),
        if (chat.isOutOfQuestions)
          _Status(
            key: const ValueKey('coach-quota'),
            text: l10n.quotaExceeded,
            color: Palette.caution,
          )
        else ...[
          if (!chat.isAsking)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final prompt in [
                  l10n.prompts.whereLost,
                  l10n.prompts.bestPlay,
                  l10n.prompts.biggestBlunder,
                ])
                  AppFilterChip(
                    label: prompt,
                    selected: false,
                    onTap: () => ask(prompt),
                  ),
              ],
            ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: TextField(
                  key: E2eKeys.coachInput,
                  controller: controller,
                  enabled: !chat.isAsking,
                  maxLength: AskCoachUseCase.maxQuestionLength,
                  maxLines: 4,
                  minLines: 1,
                  keyboardType: .multiline,
                  textInputAction: .send,
                  style: AppText.body.copyWith(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: l10n.inputHint,
                    counterText: '',
                    isDense: true,
                  ),
                  onSubmitted: ask,
                ),
              ),
              _SendButton(
                isBusy: chat.isAsking,
                onPressed: chat.isAsking ? null : () => ask(controller.text),
              ),
            ],
          ),
          if (remaining != null)
            Text(
              l10n.freeLeft(n: remaining),
              key: const ValueKey('coach-free-left'),
              style: AppText.captionFaint,
            ),
        ],
      ],
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this._isBusy, required this._onPressed});

  final bool _isBusy;
  final VoidCallback? _onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.navy3,
      borderRadius: AppRadii.brSm,
      child: InkWell(
        key: E2eKeys.coachSend,
        onTap: _onPressed,
        borderRadius: AppRadii.brSm,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Tooltip(
            message: context.t.analysis.coach.send,
            child: Center(
              child: _isBusy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send, size: 18, color: Palette.yellow),
            ),
          ),
        ),
      ),
    );
  }
}

class _SignInPrompt extends StatelessWidget {
  const _SignInPrompt({this._onSignIn});

  final VoidCallback? _onSignIn;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis.coach;

    return Row(
      key: const ValueKey('coach-sign-in'),
      spacing: 10,
      children: [
        Expanded(child: Text(l10n.signedOut, style: AppText.caption)),
        if (_onSignIn case final onSignIn?)
          GhostButton(
            onPressed: onSignIn,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(l10n.signIn),
          ),
      ],
    );
  }
}
