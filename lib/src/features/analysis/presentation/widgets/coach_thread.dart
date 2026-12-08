import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/providers.dart';
import 'package:playchess2earn/src/core/speech/providers/speech.dart';
import 'package:playchess2earn/src/core/speech/speech.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/application/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/application/coach_chat.dart';
import 'package:playchess2earn/src/features/analysis/application/coach_voice.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/usecases/ask_coach_use_case.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/coach_allowance_line.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/coach_text.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';

/// One conversation with the coach, open in the review where it is about
/// (EG-806): under the summary for the whole game, or right under a move —
/// [ply] — for that move alone. What was said, the answer as it is written,
/// the quick [prompts], the field and the questions left; or why nothing can
/// be asked now.
///
/// The moves of the game the coach names are links that take the board to
/// them through [onSeek].
class CoachThread extends HookWidget {
  const CoachThread({
    super.key,
    required this._gameId,
    required this._round,
    required this._moves,
    required this._onSeek,
    required this._prompts,
    required this._hint,
    this._ply,
    this._onSignIn,
    this._onUnlock,
  });

  final String _gameId;
  final int _round;
  final int? _ply;
  final List<MoveAnalysis> _moves;
  final ValueChanged<int> _onSeek;

  /// The questions offered with a tap.
  final List<String> _prompts;

  /// What the field says while it is empty.
  final String _hint;

  /// Takes a signed-out viewer to sign in — null where the caller cannot.
  final VoidCallback? _onSignIn;

  /// Opens more questions once none are left — null while there is no way
  /// to get them.
  final VoidCallback? _onUnlock;

  @override
  Widget build(BuildContext context) {
    // Opened at a move the list had scrolled near its edge: brought into view,
    // its bottom first, where the field is.
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;

        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 200),
          alignmentPolicy: .keepVisibleAtEnd,
        );
      });

      return null;
    }, const []);

    return Container(
      key: E2eKeys.coachThread(_ply),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: Palette.navy3.withValues(alpha: 0.6),
        borderRadius: AppRadii.brSm,
        border: const BorderDirectional(
          start: BorderSide(color: Palette.yellow, width: 2),
        ),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          _Conversation(
            gameId: _gameId,
            round: _round,
            ply: _ply,
            moves: _moves,
            onSeek: _onSeek,
          ),
          _Ask(
            gameId: _gameId,
            round: _round,
            ply: _ply,
            prompts: _prompts,
            hint: _hint,
            onSignIn: _onSignIn,
            onUnlock: _onUnlock,
          ),
        ],
      ),
    );
  }
}

/// A line saying where the recap or the coach stands, with a spinner while
/// something is coming and a retry where asking again can help.
class CoachStatusLine extends StatelessWidget {
  const CoachStatusLine({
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
    required this._ply,
    required this._moves,
    required this._onSeek,
  });

  static const _maxHeight = 320.0;

  final String _gameId;
  final int _round;
  final int? _ply;
  final List<MoveAnalysis> _moves;
  final ValueChanged<int> _onSeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chat = ref.watch(coachChatProvider(_gameId, _round, ply: _ply));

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

/// One line of the conversation: the player's at the end of the line, the
/// coach's at its start.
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
      padding: EdgeInsetsDirectional.only(
        start: _isUser ? 32 : 0,
        end: _isUser ? 0 : 16,
      ),
      child: Align(
        alignment: _isUser
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: _isUser ? Palette.yellowFill12 : Palette.navy2,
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
              Row(
                mainAxisSize: .min,
                spacing: 6,
                children: [
                  Text(
                    _isUser ? l10n.you : l10n.coachName,
                    style: AppText.label.copyWith(fontSize: 10),
                  ),
                  if (!_isUser && !_isWriting && _text.isNotEmpty)
                    CoachReadAloudButton(answer: _text),
                ],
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

/// Where a question is asked: the quick prompts, the field and the questions
/// left — or why none can be asked now.
class _Ask extends HookConsumerWidget {
  const _Ask({
    required this._gameId,
    required this._round,
    required this._ply,
    required this._prompts,
    required this._hint,
    this._onSignIn,
    this._onUnlock,
  });

  final String _gameId;
  final int _round;
  final int? _ply;
  final List<String> _prompts;
  final String _hint;
  final VoidCallback? _onSignIn;
  final VoidCallback? _onUnlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.analysis.coach;
    final controller = useTextEditingController();
    final isSignedIn = ref.watch(currentUserProvider).value != null;
    final provider = coachChatProvider(_gameId, _round, ply: _ply);
    final chat = ref.watch(provider);
    final allowance = ref.watch(coachAllowanceProvider(_gameId, _round));
    final unlock = analysisUnlockControllerProvider(_gameId, _round);
    final isSpending = ref.watch(unlock).value?.isSpending ?? false;
    // The player's chosen language, watched so a change asks in the new one:
    // the bare code the back accepts (`zh`, `pt`), even before that
    // language's translation lands (EG-804).
    final lang = ref.watch(appLanguageProvider).code;
    final speech = ref.watch(speechBridgeProvider);
    final isListening = useState(false);
    final voiceNotice = useState<String?>(null);

    // Watched so the voice lives as long as the thread that may speak.
    ref.watch(coachVoiceProvider);

    if (!isSignedIn || chat.issue == .signedOut) {
      return _SignInPrompt(onSignIn: _onSignIn);
    }

    // [isSpoken]: asked by voice, so the answer is read aloud by itself and
    // the review goes on as a conversation (EG-897).
    Future<void> ask(String question, {bool isSpoken = false}) async {
      if (question.trim().isEmpty) return;

      controller.clear();
      voiceNotice.value = null;

      final isAnswered = await ref
          .read(provider.notifier)
          .ask(question, lang: lang);

      if (!context.mounted) return;

      final reply = ref.read(provider).turns.lastOrNull;

      if (isAnswered && isSpoken && reply?.role == .assistant) {
        unawaited(
          ref.read(coachVoiceProvider.notifier).speak(reply!.text, lang: lang),
        );
      }

      // Unanswered, the question is handed back to ask again — unless the
      // player has started typing another meanwhile.
      if (!isAnswered && controller.text.isEmpty) {
        controller.text = question.trim();
      }
    }

    // One question by voice: the words fill the field as they are heard and
    // are sent once the player stops; a tap while listening stops it.
    Future<void> listen() async {
      if (isListening.value) {
        speech.stopListening();

        return;
      }

      ref.read(coachVoiceProvider.notifier).stop();
      voiceNotice.value = null;
      isListening.value = true;
      controller.clear();

      String? heard;

      try {
        heard = await speech.listen(
          lang: lang,
          onHeard: (words) => controller.text = words,
        );
      } on SpeechDeniedException {
        heard = null;

        if (context.mounted) voiceNotice.value = l10n.voice.micDenied;
      }

      if (!context.mounted) return;

      isListening.value = false;

      final question = heard?.trim() ?? '';

      if (question.isEmpty) {
        controller.clear();
        voiceNotice.value ??= l10n.voice.notHeard;

        return;
      }

      await ask(question, isSpoken: true);
    }

    // A credit spent on the round, or the packs when there is none (EG-807):
    // the caller's own way where it gives one.
    Future<void> spendOrBuy() async {
      if (allowance.creditBalance > 0) {
        await ref.read(unlock.notifier).spend();

        return;
      }

      await showAnalysisCreditPacks(context);

      ref.invalidate(unlock);
    }

    final issue = chat.issue;

    final notice = switch (issue) {
      .refused => l10n.refused,
      .failed => l10n.failed,
      .notFound => l10n.notFound,
      .gameNotFinished => l10n.gameNotFinished,
      .analysisNotReady => l10n.analysisNotReady,
      .unavailable => l10n.unavailable,
      .signedOut || .locked || .questionsExhausted || null => null,
    };

    final isLocked = allowance.isLocked;

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 10,
      children: [
        if (notice != null)
          CoachStatusLine(
            key: const ValueKey('coach-notice'),
            text: notice,
            color: issue == .refused ? Palette.inkDim : Palette.caution,
          ),
        if (isListening.value)
          CoachStatusLine(
            key: const ValueKey('coach-listening'),
            text: l10n.voice.listening,
            isBusy: true,
            color: Palette.yellow,
          )
        else if (voiceNotice.value case final text?)
          CoachStatusLine(
            key: const ValueKey('coach-voice-notice'),
            text: text,
            color: Palette.caution,
          ),
        if (!isLocked) ...[
          if (!chat.isAsking)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final prompt in _prompts)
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
                    hintText: _hint,
                    counterText: '',
                    isDense: true,
                  ),
                  onSubmitted: ask,
                ),
              ),
              if (speech.canListen)
                _MicButton(
                  isListening: isListening.value,
                  onPressed: chat.isAsking ? null : listen,
                ),
              _SendButton(
                isBusy: chat.isAsking,
                onPressed: chat.isAsking ? null : () => ask(controller.text),
              ),
            ],
          ),
        ],
        CoachAllowanceLine(
          remaining: allowance.remaining ?? chat.remainingFreeQuestions,
          isLocked: isLocked,
          isUnlocked: allowance.isUnlocked,
          creditBalance: allowance.creditBalance,
          questionsPerCredit: allowance.questionsPerCredit,
          isSpending: isSpending,
          onUnlock: _onUnlock ?? spendOrBuy,
        ),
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
      color: Palette.navy2,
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

/// Asks by voice, or stops listening while it listens (EG-897).
class _MicButton extends StatelessWidget {
  const _MicButton({required this._isListening, required this._onPressed});

  final bool _isListening;
  final VoidCallback? _onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis.coach.voice;

    return Material(
      color: _isListening ? Palette.yellowFill20 : Palette.navy2,
      borderRadius: AppRadii.brSm,
      child: InkWell(
        key: E2eKeys.coachMic,
        onTap: _onPressed,
        borderRadius: AppRadii.brSm,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Tooltip(
            message: _isListening ? l10n.stopListening : l10n.listen,
            child: Icon(
              _isListening ? Icons.stop_rounded : Icons.mic_none_rounded,
              size: 20,
              color: _onPressed == null ? Palette.inkDim : Palette.yellow,
            ),
          ),
        ),
      ),
    );
  }
}

/// Reads one coach text — an answer, or the recap — aloud, or stops it while
/// it is read; nothing where the platform cannot speak (EG-897).
class CoachReadAloudButton extends ConsumerWidget {
  const CoachReadAloudButton({
    super.key,
    required this._answer,
    this._buttonKey = E2eKeys.coachReadAloud,
  });

  final String _answer;
  final Key _buttonKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.analysis.coach.voice;

    if (!ref.watch(speechBridgeProvider).canSpeak) {
      return const SizedBox.shrink();
    }

    final isReading = ref.watch(coachVoiceProvider) == _answer;
    final lang = ref.watch(appLanguageProvider).code;

    return SizedBox(
      width: 22,
      height: 22,
      child: IconButton(
        key: _buttonKey,
        padding: EdgeInsets.zero,
        iconSize: 15,
        visualDensity: .compact,
        color: isReading ? Palette.yellow : Palette.inkDim,
        tooltip: isReading ? l10n.stopReading : l10n.readAloud,
        icon: Icon(
          isReading ? Icons.stop_circle_outlined : Icons.volume_up_outlined,
        ),
        onPressed: () => isReading
            ? ref.read(coachVoiceProvider.notifier).stop()
            : ref.read(coachVoiceProvider.notifier).speak(_answer, lang: lang),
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
