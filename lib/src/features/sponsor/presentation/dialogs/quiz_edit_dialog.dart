import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/mission_labels.dart';

/// Where a brand writes the quiz behind one of its missions.
///
/// The one screen on the platform where a sponsor's own words reach a player
/// with money attached, so it does not go live because somebody pressed save:
/// **Send for review** is a separate act, approval is a person's decision, and
/// every later edit drops it back to draft on the server. The dialog says all
/// three out loud rather than letting a brand discover them.
Future<void> showQuizEditDialog(
  BuildContext context, {
  required String slug,
  required int missionId,
}) => showDialog<void>(
  context: context,
  builder: (_) => _QuizEditDialog(slug: slug, missionId: missionId),
);

class _QuizEditDialog extends HookConsumerWidget {
  const _QuizEditDialog({required this.slug, required this.missionId});

  final String slug;
  final int missionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.campaigns.missions.quiz;
    final quiz = ref.watch(brandQuizProvider(slug, missionId));

    return quiz.when(
      loading: () => const AlertDialog(
        content: SizedBox(
          width: 520,
          height: 140,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (_, _) => AlertDialog(
        content: SizedBox(
          width: 520,
          child: Text(
            t.loadFailed,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ),
        actions: [
          GhostButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.cancel),
          ),
        ],
      ),
      data: (data) => _Editor(slug: slug, missionId: missionId, quiz: data),
    );
  }
}

class _Editor extends HookConsumerWidget {
  const _Editor({
    required this.slug,
    required this.missionId,
    required this.quiz,
  });

  final String slug;
  final int missionId;
  final SponsorQuiz quiz;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.campaigns.missions.quiz;
    final title = useTextEditingController(text: quiz.title);
    final passScore = useState(quiz.passScore);

    // The whole question list lives in one piece of state because the server
    // replaces it wholesale: a partial edit of an ordered list with an answer
    // key in it is how a question ends up pointing at an option that moved.
    final questions = useState<List<SponsorQuizQuestion>>(
      quiz.questions.isEmpty
          ? const [
              SponsorQuizQuestion(options: ['', ''], correctIndex: 0),
            ]
          : quiz.questions,
    );

    final isBusy = useState(false);
    final error = useState<String?>(null);
    final isEditable = quiz.isEditable;

    Future<void> save({required bool thenSubmit}) async {
      if (isBusy.value) return;

      final rows = questions.value;

      if (rows.isEmpty) {
        error.value = t.needsQuestion;

        return;
      }

      final isComplete = rows.every(
        (row) =>
            row.prompt.trim().isNotEmpty &&
            row.options.where((option) => option.trim().isNotEmpty).length >= 2,
      );

      if (!isComplete) {
        error.value = t.needsPrompt;

        return;
      }

      isBusy.value = true;
      error.value = null;

      try {
        await ref.read(saveQuizUseCaseProvider)(
          slug,
          missionId,
          QuizDraft(
            title: title.text.trim(),
            passScore: passScore.value.clamp(1, rows.length),
            questions: rows,
          ),
        );

        if (thenSubmit) {
          await ref.read(submitQuizUseCaseProvider)(slug, missionId);
        }

        ref.invalidate(brandQuizProvider(slug, missionId));

        if (context.mounted) Navigator.of(context).pop();
      } catch (_) {
        error.value = thenSubmit ? t.submitFailed : t.saveFailed;
      } finally {
        isBusy.value = false;
      }
    }

    final message = error.value;
    final note = quiz.reviewNote;

    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text(t.heading)),
          Pill(
            foreground: quizStatusTone(quiz.status),
            child: Text(quizStatusLabel(context, quiz.status)),
          ),
        ],
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              Text(t.moderation, style: AppText.captionFaint),
              if (note != null && note.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  t.reviewNote(note: note),
                  style: AppText.caption.copyWith(color: Palette.caution),
                ),
              ],
              if (quiz.codesTotal > 0) ...[
                const SizedBox(height: 10),
                Text(
                  t.codes(left: quiz.codesLeft, total: quiz.codesTotal),
                  style: AppText.captionFaint,
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: title,
                enabled: isEditable,
                decoration: InputDecoration(labelText: t.quizTitle),
              ),
              const SizedBox(height: 16),
              for (final (index, question) in questions.value.indexed)
                _QuestionEditor(
                  number: index + 1,
                  question: question,
                  isEditable: isEditable,
                  onChanged: (next) => questions.value = [
                    ...questions.value.take(index),
                    next,
                    ...questions.value.skip(index + 1),
                  ],
                  onRemove: questions.value.length <= 1
                      ? null
                      : () => questions.value = [
                          ...questions.value.take(index),
                          ...questions.value.skip(index + 1),
                        ],
                ),
              if (isEditable)
                Align(
                  alignment: .centerLeft,
                  child: GhostButton(
                    onPressed: () => questions.value = [
                      ...questions.value,
                      const SponsorQuizQuestion(
                        options: ['', ''],
                        correctIndex: 0,
                      ),
                    ],
                    child: Text(t.addQuestion),
                  ),
                ),
              const SizedBox(height: 16),
              _PassScore(
                value: passScore.value.clamp(1, questions.value.length),
                total: questions.value.length,
                isEditable: isEditable,
                onChanged: (next) => passScore.value = next,
              ),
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
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        if (isEditable) ...[
          GhostButton(
            onPressed: isBusy.value ? null : () => save(thenSubmit: false),
            child: Text(t.save),
          ),
          GoldButton(
            onPressed: isBusy.value ? null : () => save(thenSubmit: true),
            child: Text(t.submit),
          ),
        ],
      ],
    );
  }
}

class _QuestionEditor extends HookWidget {
  const _QuestionEditor({
    required this.number,
    required this.question,
    required this.isEditable,
    required this.onChanged,
    required this.onRemove,
  });

  final int number;
  final SponsorQuizQuestion question;
  final bool isEditable;
  final ValueChanged<SponsorQuizQuestion> onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns.missions.quiz;
    final prompt = useTextEditingController(text: question.prompt);

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Palette.navy2,
          border: Border.all(color: Palette.line),
          borderRadius: AppRadii.brMd,
        ),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    t.question(number: number),
                    style: AppText.captionStrong,
                  ),
                ),
                if (isEditable && onRemove != null)
                  GhostButton(
                    onPressed: onRemove,
                    child: Text(t.removeQuestion),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: prompt,
              enabled: isEditable,
              decoration: InputDecoration(labelText: t.prompt),
              onChanged: (value) => onChanged(question.copyWith(prompt: value)),
            ),
            const SizedBox(height: 10),
            for (final (index, option) in question.options.indexed)
              _OptionEditor(
                number: index + 1,
                option: option,
                isCorrect: question.correctIndex == index,
                isEditable: isEditable,
                onChanged: (value) => onChanged(
                  question.copyWith(
                    options: [
                      ...question.options.take(index),
                      value,
                      ...question.options.skip(index + 1),
                    ],
                  ),
                ),
                onPick: () => onChanged(question.copyWith(correctIndex: index)),
                onRemove: question.options.length <= 2
                    ? null
                    : () => onChanged(
                        question.copyWith(
                          options: [
                            ...question.options.take(index),
                            ...question.options.skip(index + 1),
                          ],
                          // The key is an index into a list that just shrank,
                          // so it is pulled back rather than left pointing past
                          // the end — or at somebody else's answer.
                          correctIndex: (question.correctIndex ?? 0) > index
                              ? (question.correctIndex ?? 0) - 1
                              : ((question.correctIndex ?? 0) == index
                                    ? 0
                                    : question.correctIndex),
                        ),
                      ),
              ),
            if (isEditable && question.options.length < 6)
              Align(
                alignment: .centerLeft,
                child: GhostButton(
                  onPressed: () => onChanged(
                    question.copyWith(options: [...question.options, '']),
                  ),
                  child: Text(t.addOption),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OptionEditor extends HookWidget {
  const _OptionEditor({
    required this.number,
    required this.option,
    required this.isCorrect,
    required this.isEditable,
    required this.onChanged,
    required this.onPick,
    required this.onRemove,
  });

  final int number;
  final String option;
  final bool isCorrect;
  final bool isEditable;
  final ValueChanged<String> onChanged;
  final VoidCallback onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns.missions.quiz;
    final text = useTextEditingController(text: option);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: t.correct,
            visualDensity: .compact,
            onPressed: isEditable ? onPick : null,
            icon: Icon(
              isCorrect
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 16,
              color: isCorrect ? Palette.green : Palette.inkDim,
            ),
          ),
          Expanded(
            child: TextField(
              controller: text,
              enabled: isEditable,
              decoration: InputDecoration(labelText: t.option(number: number)),
              onChanged: onChanged,
            ),
          ),
          if (isEditable && onRemove != null)
            IconButton(
              tooltip: t.removeOption,
              visualDensity: .compact,
              iconSize: 14,
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded, color: Palette.inkDim),
            ),
        ],
      ),
    );
  }
}

class _PassScore extends StatelessWidget {
  const _PassScore({
    required this.value,
    required this.total,
    required this.isEditable,
    required this.onChanged,
  });

  final int value;
  final int total;
  final bool isEditable;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns.missions.quiz;

    return Row(
      children: [
        Expanded(child: Text(t.passScore, style: AppText.caption)),
        DropdownButton<int>(
          value: value,
          onChanged: isEditable ? (next) => onChanged(next ?? 1) : null,
          items: List<int>.generate(total, (index) => index + 1)
              .map(
                (score) =>
                    DropdownMenuItem(value: score, child: Text('$score')),
              )
              .toList(),
        ),
      ],
    );
  }
}
