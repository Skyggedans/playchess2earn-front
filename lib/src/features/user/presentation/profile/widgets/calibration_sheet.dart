import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

/// The calibration test, one case at a time.
///
/// The questions are decided cases with their verdicts withheld — this widget
/// shows exactly what an open-case card shows and never asks the server for
/// anything more, because a candidate who could read the answer is not being
/// tested.
class CalibrationSheet extends HookConsumerWidget {
  const CalibrationSheet({super.key, required this.session});

  final CalibrationSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.tribunal;
    final position = useState(0);
    final answers = useState(<int, VoteChoice>{});
    final result = useState<CalibrationResult?>(null);
    final isSubmitting = useState(false);
    final error = useState<String?>(null);

    final questions = session.questions;
    final outcome = result.value;

    if (outcome != null) {
      return _CalibrationResultBody(result: outcome);
    }

    if (questions.isEmpty) {
      return _Note(text: t.calibrationNoCases);
    }

    final current = questions[position.value.clamp(0, questions.length - 1)];
    final isLast = position.value >= questions.length - 1;
    final hasAnsweredAll = answers.value.length == questions.length;

    Future<void> submit() async {
      isSubmitting.value = true;
      error.value = null;

      try {
        result.value = await ref
            .read(tribunalActionsProvider.notifier)
            .submitCalibration(
              sessionId: session.sessionId,
              answers: answers.value,
            );
      } on CalibrationSittingClosedException {
        // The paper is spent; the answers on screen are worth nothing now, so
        // this must not read as "try again".
        error.value = t.calibExpired;
      } catch (_) {
        error.value = t.calibSubmitFailed;
      } finally {
        isSubmitting.value = false;
      }
    }

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Text(t.calibTitle, style: AppText.h3),
        const SizedBox(height: 6),
        Text(
          t.calibIntro(total: questions.length, pass: session.passMark),
          style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.5),
        ),
        const SizedBox(height: 16),
        Text(
          t.calibQuestion(position: current.position, total: questions.length),
          style: AppText.statusLabel.copyWith(fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        Text(current.title, style: AppText.bodyStrong),
        if (current.evidence != null) ...[
          const SizedBox(height: 8),
          Text(
            current.evidence!,
            style: AppText.caption.copyWith(fontSize: 13, color: Palette.ink),
          ),
        ],
        const SizedBox(height: 14),
        Text(t.voteQuestion(type: current.title), style: AppText.captionStrong),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final choice in VoteChoice.values)
              _CalibrationChoice(
                label: switch (choice) {
                  .guilty => t.guilty,
                  .notGuilty => t.notGuilty,
                  .abstain => t.abstain,
                },
                isSelected: answers.value[current.position] == choice,
                onTap: () => answers.value = {
                  ...answers.value,
                  current.position: choice,
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            if (position.value > 0)
              GhostButton(
                onPressed: () => position.value -= 1,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Text(t.calibBack, style: AppText.captionStrong),
              ),
            const Spacer(),
            // Flexible: "Back", the progress count and the primary button
            // together are wider than the dialog on a phone.
            Flexible(
              child: Text(
                t.calibAnswered(
                  answered: answers.value.length,
                  total: questions.length,
                ),
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(color: Palette.inkFaint),
              ),
            ),
            const SizedBox(width: 12),
            GoldButton(
              // The last page submits; everything before it advances. One
              // button rather than two, so there is never a "Next" that does
              // nothing on the final question.
              onPressed: isSubmitting.value
                  ? null
                  : isLast
                  ? (hasAnsweredAll ? submit : null)
                  : () => position.value += 1,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Text(
                isLast ? t.calibSubmit : t.calibNext,
                style: AppText.captionStrong.copyWith(color: Palette.onPrimary),
              ),
            ),
          ],
        ),
        if (error.value != null) ...[
          const SizedBox(height: 10),
          Text(
            error.value!,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ],
      ],
    );
  }
}

class _CalibrationResultBody extends StatelessWidget {
  const _CalibrationResultBody({required this.result});

  final CalibrationResult result;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Text(
          result.passed
              ? t.calibPassed(score: result.score, total: result.questionsAsked)
              : t.calibFailed(
                  score: result.score,
                  total: result.questionsAsked,
                ),
          style: AppText.h3.copyWith(
            color: result.passed ? Palette.green : Palette.ink,
          ),
        ),
        if (!result.passed && result.retakeAvailableAt != null) ...[
          const SizedBox(height: 8),
          Text(
            t.retakeAvailable(date: _date(result.retakeAvailableAt!)),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
        ],
        const SizedBox(height: 16),
        GhostButton(
          onPressed: () => Navigator.of(context).pop(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Text(t.calibClose, style: AppText.captionStrong),
        ),
      ],
    );
  }
}

class _CalibrationChoice extends StatelessWidget {
  const _CalibrationChoice({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellowFill16 : Palette.navy2,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: isSelected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Text(
          label,
          style: AppText.captionStrong.copyWith(
            fontSize: 12.5,
            color: isSelected ? Palette.yellow : Palette.ink,
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Text(text, style: AppText.caption.copyWith(color: Palette.inkDim)),
    );
  }
}

String _date(DateTime at) =>
    '${at.day.toString().padLeft(2, '0')}.${at.month.toString().padLeft(2, '0')}.${at.year}';

/// Opens the calibration sheet on the root navigator, like every other dialog.
Future<void> showCalibrationSheet(
  BuildContext context, {
  required CalibrationSession session,
}) => showDialog<void>(
  context: context,
  builder: (context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: SingleChildScrollView(child: CalibrationSheet(session: session)),
      ),
    ),
  ),
);
