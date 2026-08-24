import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

/// The sponsor's quiz, taken. Returns true once it has been passed.
///
/// Grading happens on the server and nothing here knows the answers — the
/// attempt arrives with every `correctIndex` null, which is what stops the
/// quiz being passed with the network tab open while real money sits behind
/// it. A failed attempt is told how many were right and never which: naming
/// the miss would let somebody walk the quiz one question at a time.
Future<bool?> showQuizDialog(BuildContext context, {required int missionId}) =>
    showDialog<bool>(
      context: context,
      builder: (_) => _QuizDialog(missionId: missionId),
    );

class _QuizDialog extends HookConsumerWidget {
  const _QuizDialog({required this.missionId});

  final int missionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.missions.quiz;
    final attempt = ref.watch(missionQuizProvider(missionId));

    return attempt.when(
      loading: () => const AlertDialog(
        content: SizedBox(
          width: 420,
          height: 120,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      // One message for every reason at once — no such quiz, not approved, not
      // eligible — because the server withholds which on purpose.
      error: (_, _) => AlertDialog(
        content: SizedBox(
          width: 420,
          child: Text(
            t.loadFailed,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ),
        actions: [
          GhostButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.close),
          ),
        ],
      ),
      data: (quiz) => _Form(missionId: missionId, quiz: quiz),
    );
  }
}

class _Form extends HookConsumerWidget {
  const _Form({required this.missionId, required this.quiz});

  final int missionId;
  final QuizAttempt quiz;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.missions.quiz;
    final picked = useState<Map<int, int>>(const {});
    final isBusy = useState(false);
    final result = useState<QuizResult?>(null);
    final error = useState<String?>(null);

    Future<void> submit() async {
      if (isBusy.value) return;

      if (picked.value.length < quiz.questions.length) {
        error.value = t.answerAll;

        return;
      }

      isBusy.value = true;
      error.value = null;

      try {
        final answers = List<int>.generate(
          quiz.questions.length,
          (index) => picked.value[index] ?? 0,
        );

        final graded = await ref.read(answerQuizUseCaseProvider)(
          missionId,
          answers,
        );

        result.value = graded;

        // A pass moves the claim to claimable on the server, so the card has
        // to be re-read before it can offer to collect.
        if (graded.passed) ref.invalidate(myMissionClaimsProvider);
      } catch (_) {
        error.value = t.sendFailed;
      } finally {
        isBusy.value = false;
      }
    }

    final graded = result.value;
    final message = error.value;

    return AlertDialog(
      title: Text(quiz.title),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              Text(t.pass(count: quiz.passScore), style: AppText.captionFaint),
              const SizedBox(height: 14),
              for (final (index, question) in quiz.questions.indexed)
                _Question(
                  number: index + 1,
                  question: question,
                  selected: picked.value[index],
                  onSelect: (option) =>
                      picked.value = {...picked.value, index: option},
                ),
              if (graded != null) ...[
                const SizedBox(height: 6),
                _Verdict(result: graded, total: quiz.questions.length),
              ],
              if (message != null) ...[
                const SizedBox(height: 12),
                Text(
                  message,
                  style: AppText.caption.copyWith(color: Palette.red),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        GhostButton(
          onPressed: () => Navigator.of(context).pop(graded?.passed ?? false),
          child: Text(t.close),
        ),
        // Gone once it is passed: there is nothing left to send, and a button
        // that resubmitted a passed quiz would only risk unsettling it.
        if (graded?.passed != true)
          GoldButton(
            onPressed: isBusy.value ? null : submit,
            child: Text(graded == null ? t.submit : t.retry),
          ),
      ],
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({
    required this.number,
    required this.question,
    required this.selected,
    required this.onSelect,
  });

  final int number;
  final SponsorQuizQuestion question;
  final int? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text('$number. ${question.prompt}', style: AppText.captionStrong),
          const SizedBox(height: 6),
          for (final (index, option) in question.options.indexed)
            InkWell(
              onTap: () => onSelect(index),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      index == selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 16,
                      color: index == selected
                          ? Palette.yellow
                          : Palette.inkDim,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(option, style: AppText.caption)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.result, required this.total});

  final QuizResult result;
  final int total;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.missions.quiz;

    if (result.passed) {
      return Text(
        t.passed(correct: result.correct, total: total),
        style: AppText.caption.copyWith(color: Palette.green),
      );
    }

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(
          t.failed(
            correct: result.correct,
            total: total,
            need: result.passScore,
          ),
          style: AppText.caption.copyWith(color: Palette.caution),
        ),
        const SizedBox(height: 4),
        Text(t.failedNote, style: AppText.captionFaint),
      ],
    );
  }
}
