import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/support_contact.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/application/reputation_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/appeal_evidence.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/errors/appeal_exception.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/reputation_band_ui.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/panelist_row.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/appeal_evidence.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/lockout_shell.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';
import 'package:url_launcher/url_launcher.dart';

/// The appeal against a Tribunal verdict — the mockup's `FpbAppeal`,
/// `FpbStatus`, `FpbUpheld` and `FpbRejected`, as ONE page.
///
/// Four mockup screens, one URL, because there is exactly one appeal object per
/// case: which of them a player sees is a property of that object, not of where
/// they clicked. That is also what makes the notification's deep link work —
/// `/appeal` means "my appeal", whatever stage it is at, before it exists and
/// after it is decided.
///
/// The case comes from the signed-in player's lock rather than the URL: they
/// have at most one, and a case id in the path would invite people to type
/// somebody else's (the server 403s that, but the screen should not ask).
///
/// Full-bleed and outside [MainScaffold] — see `_isFullBleed` in the router for
/// why it has to be, in both directions.
class AppealPage extends ConsumerWidget {
  const AppealPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.lockout.appeal;

    return ref
        .watch(_appealProvider)
        .when(
          loading: () =>
              const LockoutShell(children: [PfCard(child: PfCardSpinner())]),
          error: (_, _) =>
              LockoutShell(children: [PfCard(child: PfMuted(t.loadError))]),
          data: (state) => state == null
              ? LockoutShell(
                  children: [
                    PfCard(title: t.noCaseTitle, child: PfMuted(t.noCaseBody)),
                  ],
                )
              : _AppealBody(state: state),
        );
  }
}

/// The one appeal this player has, at whatever stage it is at — or null when
/// there is genuinely nothing to show.
///
/// Two sources. A standing lock names its case, which covers everybody who is
/// still locked — filing an appeal leaves the lock where it is. And when there
/// is no lock — a player who WON, so the lock that named the case is gone,
/// arriving from the e-mail on a fresh session — the server answers "your
/// latest appeal" directly. Without that second source the decision would
/// disappear at the exact moment it took effect.
final _appealProvider = FutureProvider.autoDispose<AppealState?>((ref) async {
  final caseId = ref.watch(currentUserProvider).value?.lock?.caseId;

  if (caseId != null) return ref.watch(appealStateProvider(caseId).future);

  return ref.watch(myAppealProvider.future);
});

/// Which of the three states the one appeal object is in.
///
/// A filed appeal outranks [AppealState.canAppeal]: filing one flips `canAppeal`
/// to false with `blockedBy: ALREADY_APPEALED`, and reading that as a refusal
/// would answer "where is my appeal?" with "you may not appeal".
class _AppealBody extends StatelessWidget {
  const _AppealBody({required this.state});

  final AppealState state;

  /// The column cap for the two states that carry a rail. The decision screens
  /// are a single narrow column, like the lockout page they follow from.
  static const double _wide = 1080;

  @override
  Widget build(BuildContext context) {
    if (state.hasAppeal) {
      // A resolved appeal with no outcome recorded is not a decision anybody
      // can be told — it reads as still pending rather than as a blank verdict.
      if (state.isDecided && state.appealOutcome != null) {
        return LockoutShell(children: [_Decision(state: state)]);
      }

      return LockoutShell(
        maxWidth: _wide,
        children: [_InReview(state: state)],
      );
    }

    if (state.canAppeal) {
      return LockoutShell(
        maxWidth: _wide,
        children: [_AppealForm(state: state)],
      );
    }

    return LockoutShell(children: [_Blocked(reason: state.blockedBy)]);
  }
}

// ---- shared chrome ----------------------------------------------------------

/// The mockup's `pf-layout`: a main column beside a 320px rail, stacking when
/// the window can no longer hold both. Same breakpoint as the profile tabs.
class _MainAndRail extends StatelessWidget {
  const _MainAndRail({required this.main, required this.rail});

  final List<Widget> main;
  final List<Widget> rail;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.isNarrowerThan(Breakpoints.laptop);

        final mainColumn = Column(
          crossAxisAlignment: .stretch,
          spacing: 18,
          children: main,
        );

        final railColumn = Column(
          crossAxisAlignment: .stretch,
          spacing: 18,
          children: rail,
        );

        if (isStacked) {
          return Column(
            crossAxisAlignment: .stretch,
            spacing: 18,
            children: [mainColumn, railColumn],
          );
        }

        return Row(
          crossAxisAlignment: .start,
          children: [
            Expanded(child: mainColumn),
            const SizedBox(width: 22),
            SizedBox(width: 320, child: railColumn),
          ],
        );
      },
    );
  }
}

/// The page headline (the mockup's `fpb-hero`): a tinted round badge over a
/// title and a paragraph.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 74,
          height: 74,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            shape: .circle,
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Icon(icon, size: 32, color: color),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          textAlign: .center,
          style: AppText.display.copyWith(fontSize: 30),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Text(
            body,
            textAlign: .center,
            style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.6),
          ),
        ),
      ],
    );
  }
}

/// One entry of a rail list (the mockup's `pf-modreq li`): a small badge and a
/// line of copy.
class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.badge, required this.text});

  final Widget badge;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: .start,
      children: [
        badge,
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            text,
            style: AppText.caption.copyWith(fontSize: 13, height: 1.45),
          ),
        ),
      ],
    );
  }
}

/// A numbered rail badge — the ordered steps of "who reviews your appeal".
class _NumberBadge extends StatelessWidget {
  const _NumberBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Palette.yellowFill16,
        shape: .circle,
      ),
      child: Text(
        '$number',
        style: AppText.badge.copyWith(color: Palette.yellow, fontSize: 11),
      ),
    );
  }
}

/// A tick rail badge — a promise that already holds, rather than a step.
class _TickBadge extends StatelessWidget {
  const _TickBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Palette.greenFill16,
        shape: .circle,
      ),
      child: const Icon(Icons.check, size: 12, color: Palette.green),
    );
  }
}

/// A cross rail badge — the other way it can go.
class _CrossBadge extends StatelessWidget {
  const _CrossBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      alignment: .center,
      decoration: const BoxDecoration(color: Palette.redFill16, shape: .circle),
      child: const Icon(Icons.close, size: 12, color: Palette.red),
    );
  }
}

/// "While you wait" — what holds while the form is being written. The review
/// screen says the same with figures, in its own rail.
class _WhileYouWaitCard extends StatelessWidget {
  const _WhileYouWaitCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.appeal.wait;

    return PfCard(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          for (final line in [t.w1, t.w2, t.w3])
            _RuleRow(badge: const _TickBadge(), text: line),
        ],
      ),
    );
  }
}

// ---- (a) the form -----------------------------------------------------------

/// The appeal form: a statement, optional evidence files, and a confirmation.
///
/// The files (EG-783) are checked here against the server's rules — at most
/// five, 10 MB each, images, PDF or plain text — so a refusal costs no upload,
/// and can be removed until the appeal is sent. They go up one at a time onto
/// the filed appeal, each with its own bar, and the form stays on screen until
/// the last has gone.
///
/// The mockup's "← Back to the case" link is also dropped: back is the browser
/// button and the app bar arrow, never a second in-page navigation model.
class _AppealForm extends HookConsumerWidget {
  const _AppealForm({required this.state});

  final AppealState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.lockout.appeal;

    final controller = useTextEditingController();
    final field = useValueListenable(controller);
    final isConfirmed = useState(false);
    final isSending = useState(false);
    final error = useState<String?>(null);
    final files = useState<List<AppealEvidenceFile>>(const []);
    final rejections = useState<List<AppealEvidenceRejection>>(const []);
    final progress = useState<List<double>?>(null);
    final uploading = useState<int?>(null);

    final length = field.text.trim().length;
    final isLongEnough = length >= state.minStatementChars;
    final isReady = isLongEnough && isConfirmed.value;

    Future<void> addFiles() async {
      final picked = await ref.read(appealEvidencePickerProvider).pick();

      if (picked.isEmpty || !context.mounted) return;

      final selection = checkAppealEvidence(
        picked,
        alreadyChosen: files.value.length,
      );

      files.value = [...files.value, ...selection.accepted];
      rejections.value = selection.rejected;
    }

    void removeFile(int index) {
      files.value = [
        for (final (i, file) in files.value.indexed)
          if (i != index) file,
      ];
      rejections.value = const [];
    }

    void onProgress(int index, double sent) {
      if (!context.mounted) return;

      uploading.value = index;
      progress.value = [
        for (final (i, share) in (progress.value ?? const <double>[]).indexed)
          i == index ? sent : share,
      ];
    }

    Future<void> submit() async {
      isSending.value = true;
      error.value = null;

      final evidence = files.value;

      try {
        await ref
            .read(tribunalActionsProvider.notifier)
            .submitAppeal(
              caseId: state.originalCaseId,
              statement: controller.text.trim(),
              evidence: evidence,
              onProgress: (index, sent) {
                // The appeal itself is filed: the bars start once the
                // first file begins, never for a filing that failed.
                if (progress.value == null && context.mounted) {
                  progress.value = List.filled(evidence.length, 0);
                }

                onProgress(index, sent);
              },
            );
      } on AppealNoReviewersException {
        // NOT a rejection: the window is untouched and the appeal was never
        // spent. Saying "couldn't send" here would read as "you have used your
        // one appeal" to the person least able to risk that.
        if (context.mounted) error.value = t.form.noReviewers;
      } catch (_) {
        if (context.mounted) error.value = t.form.failed;
      }

      // On success this widget is already being replaced by the review view, so
      // its hooks are gone — only a still-mounted form needs its button back.
      if (context.mounted) {
        isSending.value = false;
        progress.value = null;
        uploading.value = null;
      }
    }

    final sendingLabel = switch ((uploading.value, files.value.length)) {
      (final index?, final count) => t.form.uploading(
        index: index + 1,
        count: count,
      ),
      _ => t.form.sending,
    };

    return _MainAndRail(
      main: [
        PfCard(
          title: t.form.title(id: state.originalCaseId),
          action: _CaseChip(caseId: state.originalCaseId),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Text(t.form.statementLabel, style: AppText.fieldLabel),
              const SizedBox(height: 6),
              Text(
                t.form.statementHint,
                style: AppText.caption.copyWith(fontSize: 12.5, height: 1.5),
              ),
              const SizedBox(height: 10),
              TextField(
                key: E2eKeys.appealStatement,
                controller: controller,
                minLines: 6,
                maxLines: 14,
                keyboardType: .multiline,
                style: AppText.body.copyWith(fontSize: 13.5, height: 1.5),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Palette.navy1,
                  hintText: t.form.placeholder,
                  hintStyle: AppText.caption.copyWith(
                    fontSize: 12.5,
                    color: Palette.inkFaint,
                  ),
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(
                    borderRadius: AppRadii.brMd,
                    borderSide: const BorderSide(color: Palette.line),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // The minimum is the server's number, rendered rather than
              // hardcoded: a form that demands a different length than the
              // endpoint enforces rejects people for no stated reason.
              Text(
                t.form.counter(count: length, min: state.minStatementChars),
                style: AppText.captionStrong.copyWith(
                  fontSize: 12.5,
                  color: isLongEnough ? Palette.green : Palette.inkFaint,
                ),
              ),
              const SizedBox(height: 20),
              AppealEvidenceField(
                files: files.value,
                rejections: rejections.value,
                progress: progress.value,
                onAdd: isSending.value ? null : addFiles,
                onRemove: removeFile,
              ),
              ?switch (state.appealDeadline) {
                final deadline? => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    t.form.deadline(date: _dateTime(deadline)),
                    style: AppText.captionMedium.copyWith(fontSize: 12.5),
                  ),
                ),
                _ => null,
              },
              const SizedBox(height: 16),
              _ConfirmCheck(
                key: E2eKeys.appealConfirm,
                isChecked: isConfirmed.value,
                label: t.form.confirm,
                onChanged: (value) => isConfirmed.value = value,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: .center,
                children: [
                  GoldButton(
                    key: E2eKeys.appealSubmit,
                    onPressed: isReady && !isSending.value ? submit : null,
                    child: Text(
                      isSending.value ? sendingLabel : t.form.submit,
                      style: AppText.actionStrong,
                    ),
                  ),
                  // Which condition is unmet, next to the button that is
                  // waiting on it — never a disabled control with no reason.
                  ?switch (isReady) {
                    false => Text(
                      isLongEnough ? t.form.needConfirm : t.form.needLonger,
                      style: AppText.captionMedium.copyWith(fontSize: 12.5),
                    ),
                    true => null,
                  },
                ],
              ),
              ?switch (error.value) {
                final message? => Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    message,
                    style: AppText.captionStrong.copyWith(
                      fontSize: 12.5,
                      height: 1.5,
                      color: Palette.red,
                    ),
                  ),
                ),
                _ => null,
              },
            ],
          ),
        ),
      ],
      rail: const [_WhoReviewsCard(), _WhileYouWaitCard()],
    );
  }
}

/// The "I understand" gate on the submit button (the mockup's `fpb-check`).
///
/// Hand-rolled rather than a [Checkbox] so the tick sits in the page's own
/// palette without a local theme override, and so the whole row — box and
/// sentence together — is the tap target.
class _ConfirmCheck extends StatelessWidget {
  const _ConfirmCheck({
    super.key,
    required this.isChecked,
    required this.label,
    required this.onChanged,
  });

  final bool isChecked;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: .opaque,
      onTap: () => onChanged(!isChecked),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isChecked ? Palette.yellowFill16 : Palette.navy1,
              borderRadius: AppRadii.brSm,
              border: Border.all(
                color: isChecked ? Palette.lineStrong : Palette.line,
              ),
            ),
            child: isChecked
                ? const Icon(Icons.check, size: 13, color: Palette.yellow)
                : null,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              label,
              style: AppText.caption.copyWith(fontSize: 13, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

/// The case the form answers and how it was decided (the mockup's chip in the
/// form's header), in the verdict's colour. Nothing until the case loads — the
/// title already names it, so a spinner here would only add noise.
class _CaseChip extends ConsumerWidget {
  const _CaseChip({required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.lockout;
    final resolved = ref.watch(archivedCaseProvider(caseId)).value;

    if (resolved == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: const BoxDecoration(
        color: Palette.redFill16,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        t.appeal.form.caseChip(
          type: t.happened.human[resolved.type.name] ?? resolved.title,
          agree: resolved.agree,
          total: resolved.total,
        ),
        style: AppText.statusLabel.copyWith(color: Palette.red),
      ),
    );
  }
}

class _WhoReviewsCard extends StatelessWidget {
  const _WhoReviewsCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.appeal.who;

    return PfCard(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          for (final (i, rule) in [t.r1, t.r2, t.r3, t.r4].indexed)
            _RuleRow(
              badge: _NumberBadge(number: i + 1),
              text: rule,
            ),
        ],
      ),
    );
  }
}

// ---- (b) in review ----------------------------------------------------------

/// Where a filed appeal stands: a three-step timeline, the statement that was
/// sent, and — in the rail — what either outcome does and where the money is
/// meanwhile.
///
/// The two dates are printed absolutely rather than counted down. A ticking
/// "2 d 14 h left" on the screen of somebody waiting to hear whether they get
/// their account back turns the wait into the content; a date they can put in a
/// calendar does not, and it cannot go stale on a backgrounded tab.
class _InReview extends StatelessWidget {
  const _InReview({required this.state});

  final AppealState state;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.appeal;

    // A split fresh panel decides nothing: the appeal goes to staff, so the
    // vote is over and the decision is what is happening now.
    final isEscalated = state.appealStatus == .escalated;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _Hero(
          icon: Icons.gavel_rounded,
          color: Palette.yellow,
          title: t.review.title,
          // An escalated appeal is still in review, but not by the panel — the
          // fresh one split and it went to staff, which is exactly what step 3
          // of "how it works" promises and what nothing in the app ever said.
          body: state.appealStatus == .escalated
              ? t.review.subEscalated(id: state.originalCaseId)
              : t.review.sub(id: state.originalCaseId),
        ),
        const SizedBox(height: 22),
        _MainAndRail(
          main: [
            PfCard(
              title: t.review.whereTitle,
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  _TimelineStep(
                    status: .done,
                    number: 1,
                    title: t.review.step1Title,
                    when: switch (state.appealFiledAt) {
                      final filed? => t.review.step1When(
                        date: _dateTime(filed),
                      ),
                      null => t.review.step1WhenUnknown,
                    },
                    body: t.review.step1Body(id: state.originalCaseId),
                  ),
                  _TimelineStep(
                    status: isEscalated ? .done : .current,
                    number: 2,
                    title: isEscalated
                        ? t.review.step2TitleEscalated
                        : t.review.step2Title,
                    when: switch ((
                      state.appealVotesIn,
                      state.appealVotesNeeded,
                    )) {
                      _ when isEscalated => t.review.step2WhenEscalated,
                      // Blind: counts only, never who voted which way, until
                      // every vote is in — exactly like the original panel.
                      (final votesIn?, final needed?) => t.review.step2When(
                        count: votesIn,
                        needed: needed,
                      ),
                      _ => t.review.step2WhenUnknown,
                    },
                    body: isEscalated
                        ? t.review.step2BodyEscalated
                        : t.review.step2Body,
                  ),
                  _TimelineStep(
                    status: isEscalated ? .current : .next,
                    number: 3,
                    title: t.review.step3Title,
                    when: switch (state.appealClosesAt) {
                      // The panel's closing date no longer applies: staff
                      // decide on their own time.
                      _ when isEscalated => t.review.step3WhenEscalated,
                      final closes? => t.review.step3When(
                        date: _dateTime(closes),
                      ),
                      null => t.review.step3WhenUnknown,
                    },
                    body: isEscalated
                        ? t.review.step3BodyEscalated
                        : t.review.step3Body,
                    isLast: true,
                  ),
                ],
              ),
            ),
            // The server's copy — the one the panel reads — so it is the same
            // after a reload as right after filing. A backend from before the
            // field sends none, and then there is nothing to quote.
            ?switch (state.statement) {
              final statement? => PfCard(
                title: t.review.sentTitle,
                action: switch (state.appealFiledAt) {
                  final filed? => Text(
                    t.filedAt(date: _dateTime(filed)),
                    style: AppText.captionStrong.copyWith(
                      color: Palette.inkDim,
                    ),
                  ),
                  null => null,
                },
                child: Text(
                  '“$statement”',
                  style: AppText.body.copyWith(fontSize: 13.5, height: 1.6),
                ),
              ),
              null => null,
            },
            ?switch (state.appealCaseId) {
              final appealCaseId? => AppealFilesCard(
                appealCaseId: appealCaseId,
                isOpen: state.isInReview,
              ),
              null => null,
            },
          ],
          rail: [
            _TwoOutcomesCard(clawedBack: state.clawedBack),
            _MoneyMeanwhileCard(clawedBack: state.clawedBack),
          ],
        ),
      ],
    );
  }
}

/// What each outcome does (the mockup's "The two outcomes"), with the case's
/// money in it.
///
/// Nothing is frozen, so neither line unfreezes anything: the case's money was
/// taken at the verdict and paid to the opponent. Overturned, the platform pays
/// it back; standing, it stays where it is.
class _TwoOutcomesCard extends StatelessWidget {
  const _TwoOutcomesCard({required this.clawedBack});

  /// What the verdict took, or null when it took nothing.
  final double? clawedBack;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.appeal.review;
    final amount = clawedBack?.toStringAsFixed(2);

    return PfCard(
      title: t.outcomesTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          _RuleRow(
            badge: const _TickBadge(),
            text: amount == null
                ? t.outcomeOverturnedPlain
                : t.outcomeOverturned(amount: amount),
          ),
          _RuleRow(
            badge: const _CrossBadge(),
            text: amount == null
                ? t.outcomeStandsPlain
                : t.outcomeStands(amount: amount),
          ),
        ],
      ),
    );
  }
}

/// Where the money is while the panel reads (the mockup's "Meanwhile, your
/// money"): the available balance, withdrawable any time, and what the case
/// took, already with the opponent. No row for a case that took nothing.
class _MoneyMeanwhileCard extends ConsumerWidget {
  const _MoneyMeanwhileCard({required this.clawedBack});

  final double? clawedBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.lockout.appeal.review;
    final available = ref.watch(walletBalanceProvider).value?.availableUsd;
    final taken = clawedBack;

    return PfCard(
      title: t.moneyTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          _MoneyLine(
            label: t.moneyAvailable,
            state: t.moneyFree,
            color: Palette.green,
            amount: available,
          ),
          if (taken != null)
            _MoneyLine(
              label: t.moneyTaken,
              state: t.moneyTakenState,
              color: Palette.red,
              amount: taken,
            ),
        ],
      ),
    );
  }
}

/// One line of the money rail (the mockup's `fpb-mrow`): a label and its
/// state on the left, the figure on the right — none while it loads.
class _MoneyLine extends StatelessWidget {
  const _MoneyLine({
    required this.label,
    required this.state,
    required this.color,
    required this.amount,
  });

  final String label;
  final String state;
  final Color color;
  final double? amount;

  @override
  Widget build(BuildContext context) {
    final value = amount;

    return Row(
      children: [
        Expanded(
          child: Wrap(
            crossAxisAlignment: .center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(label, style: AppText.bodyStrong.copyWith(fontSize: 13)),
              Text(
                state.toUpperCase(),
                style: AppText.statusLabel.copyWith(
                  fontSize: 10.5,
                  color: color,
                ),
              ),
            ],
          ),
        ),
        if (value != null)
          Text(
            context.t.user.lockout.appeal.review.amount(
              amount: value.toStringAsFixed(2),
            ),
            style: AppText.bodyStrong.copyWith(fontSize: 13),
          ),
      ],
    );
  }
}

enum _StepStatus { done, current, next }

/// One rung of the review timeline (the mockup's `fpb-tl-step`).
class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.status,
    required this.number,
    required this.title,
    required this.when,
    required this.body,
    this.isLast = false,
  });

  final _StepStatus status;
  final int number;
  final String title;
  final String when;
  final String body;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      .done => Palette.green,
      .current => Palette.yellow,
      .next => Palette.inkFaint,
    };

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Column(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  shape: .circle,
                  border: Border.all(color: color.withValues(alpha: 0.35)),
                ),
                child: status == .done
                    ? Icon(Icons.check, size: 14, color: color)
                    : Text(
                        '$number',
                        style: AppText.badge.copyWith(
                          color: color,
                          fontSize: 12,
                        ),
                      ),
              ),
              // The thread between the rungs, so the three read as one run
              // rather than as three unrelated cards.
              if (!isLast) Container(width: 2, height: 26, color: Palette.line),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Wrap(
                  crossAxisAlignment: .center,
                  spacing: 9,
                  runSpacing: 4,
                  children: [
                    Text(
                      title,
                      style: AppText.bodyStrong.copyWith(fontSize: 14),
                    ),
                    Text(
                      when,
                      style: AppText.captionStrong.copyWith(
                        fontSize: 12.5,
                        color: color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  body,
                  style: AppText.caption.copyWith(fontSize: 12.5, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---- (c) decided ------------------------------------------------------------

/// The decision, either way.
///
/// One widget rather than two screens: the shape is identical — a hero, what
/// it means, and the fresh panel's votes — and only the colour, the words and
/// the direction differ. Splitting them invited the two halves to drift, and
/// the rejected half is the one nobody would keep polished.
class _Decision extends StatelessWidget {
  const _Decision({required this.state});

  final AppealState state;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.appeal;
    final isUpheld = state.isUpheld;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _Hero(
          icon: isUpheld ? Icons.check_rounded : Icons.gavel_rounded,
          color: isUpheld ? Palette.green : Palette.red,
          title: isUpheld ? t.upheld.title : t.rejected.title,
          body: isUpheld ? t.upheld.sub : t.rejected.sub,
        ),
        const SizedBox(height: 22),
        if (isUpheld)
          _UpheldCard(state: state)
        else
          _RejectedCard(state: state),
        const SizedBox(height: 14),
        ?switch (state.appealCaseId) {
          final appealCaseId? => _FreshPanelCard(caseId: appealCaseId),
          null => null,
        },
        if (isUpheld) ...[
          const SizedBox(height: 24),
          const Center(child: _BackToLobbyButton()),
        ],
      ],
    );
  }
}

/// "Everything is restored" (the mockup's `FpbUpheld`): five things, each with
/// its figure, and each only once it is true.
///
/// The money is said to be back only once the platform has paid it back —
/// the opponent keeps their refund, so it is the platform's money, and it is
/// not "back" a moment before it arrives.
class _UpheldCard extends ConsumerWidget {
  const _UpheldCard({required this.state});

  final AppealState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.lockout.appeal.upheld;
    final user = ref.watch(currentUserProvider).value;

    final reputation = user == null
        ? null
        : ref.watch(reputationProvider(user.id)).value;

    final taken = state.clawedBack;

    final lines = [
      t.unlocked,
      if (taken != null && state.clawbackReturnedAt != null)
        t.moneyBack(amount: taken.toStringAsFixed(2)),
      switch (reputation) {
        final standing? => t.reputation(
          score: standing.score,
          band: standing.band.label(context),
        ),
        null => t.reputationPlain,
      },
      t.archive(id: state.originalCaseId),
      t.opponent,
    ];

    return PfCard(
      title: t.restoredTitle,
      action: switch (state.overturnedAt) {
        final overturned? => Text(
          t.overturnedAt(date: _dateTime(overturned)),
          style: AppText.captionStrong.copyWith(color: Palette.inkDim),
        ),
        null => null,
      },
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          for (final line in lines)
            _RuleRow(badge: const _TickBadge(), text: line),
        ],
      ),
    );
  }
}

/// "Back to the lobby →": re-reads the session first, so the lock the server
/// lifted is gone here too, then opens the lobby — opened before, the gate
/// would put the lockout straight back up over it.
class _BackToLobbyButton extends HookConsumerWidget {
  const _BackToLobbyButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLeaving = useState(false);

    Future<void> leave() async {
      // Taken before the await: re-reading the session rebuilds this page,
      // and this button may be gone by the time the read lands.
      final router = GoRouter.of(context);

      isLeaving.value = true;

      try {
        await ref.read(tribunalActionsProvider.notifier).reloadSession();
      } finally {
        if (context.mounted) isLeaving.value = false;
      }

      router.go(const HomeRoute().location);
    }

    return GoldButton(
      key: E2eKeys.appealBackToLobby,
      onPressed: isLeaving.value ? null : leave,
      child: Text(
        context.t.user.lockout.appeal.upheld.lobby,
        style: AppText.actionStrong,
      ),
    );
  }
}

/// "What happens now" (the mockup's `FpbRejected`): what stays the player's,
/// what went, and the term — with the figures, and with the ways out.
///
/// The mockup's "withdraw it any time in the next 90 days" is not said: no
/// rule on the server sets such a deadline. Its "Export my games & data" is
/// "Export my games": there is a PGN export and no data export.
class _RejectedCard extends ConsumerWidget {
  const _RejectedCard({required this.state});

  final AppealState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.lockout.appeal.rejected;
    final available = ref.watch(walletBalanceProvider).value?.availableUsd;
    final user = ref.watch(currentUserProvider).value;
    final lock = user?.lock;
    final taken = state.clawedBack;

    return PfCard(
      title: t.meansTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          _RuleRow(
            badge: const _TickBadge(),
            text: switch (available) {
              final amount? => t.available(amount: amount.toStringAsFixed(2)),
              null => t.availablePlain,
            },
          ),
          if (taken != null)
            _RuleRow(
              badge: const _CrossBadge(),
              text: t.taken(amount: taken.toStringAsFixed(2)),
            ),
          if (lock != null)
            _RuleRow(
              badge: const _CrossBadge(),
              text: switch (lock.lockedUntil) {
                final until? => t.lockUntil(
                  date: DateFormat.yMMMd(appDateLocale).format(until),
                ),
                null => t.lockPermanent,
              },
            ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              // Pushed over this page: under a lock the gate draws the form
              // over the lockout, and closing it comes back here.
              GhostButton(
                onPressed: () =>
                    const WalletWithdrawRoute().push<void>(context),
                child: Text(switch (available) {
                  final amount? => t.withdraw(
                    amount: amount.toStringAsFixed(2),
                  ),
                  null => t.withdrawPlain,
                }, style: AppText.actionStrong),
              ),
              _ExportGamesButton(user: user),
              GhostButton(
                onPressed: () => unawaited(
                  launchUrl(
                    Uri(scheme: 'mailto', path: supportEmail),
                    mode: .externalApplication,
                  ),
                ),
                child: Text(t.support, style: AppText.actionStrong),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Export my games": the player's whole history as one PGN file — the same
/// export the profile's history offers, over every game instead of a page.
class _ExportGamesButton extends HookConsumerWidget {
  const _ExportGamesButton({required this.user});

  /// Null while the session resolves; the button waits for it.
  final User? user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.lockout.appeal.rejected;
    final isBusy = useState(false);
    final owner = user;

    Future<void> export(User owner) async {
      final messenger = ScaffoldMessenger.of(context);

      isBusy.value = true;

      try {
        final export = await ref
            .read(gamesPgnProvider.notifier)
            .exportHistory(userId: owner.id, name: owner.nickname);

        if (export.pgn.trim().isEmpty) {
          messenger.showSnackBar(SnackBar(content: Text(t.exportEmpty)));
        }
      } on Object {
        messenger.showSnackBar(SnackBar(content: Text(t.exportFailed)));
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return GhostButton(
      onPressed: owner == null || isBusy.value ? null : () => export(owner),
      child: Text(t.export, style: AppText.actionStrong),
    );
  }
}

/// The fresh panel's votes, read from the public archive.
///
/// A decided appeal is a resolved case like any other, so its full panel —
/// names, votes and written reasoning — is already public and comes back from
/// the endpoint the Tribunal tab and the lockout screen both use. Rendering it
/// with [PanelistRow] rather than a second implementation keeps the appeal's
/// panel and the original's looking like what they are: the same thing, twice.
class _FreshPanelCard extends ConsumerWidget {
  const _FreshPanelCard({required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.lockout.appeal.panel;

    return ref
        .watch(archivedCaseProvider(caseId))
        .when(
          loading: () => PfCard(title: t.title, child: const PfCardSpinner()),
          // The decision above still stands on its own; a missing panel must
          // not take the answer down with it.
          error: (_, _) => PfCard(title: t.title, child: PfMuted(t.cantLoad)),
          data: (resolved) => PfCard(
            title: t.title,
            action: _OutcomeChip(resolved: resolved),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                for (final panelist in resolved.panel)
                  PanelistRow(
                    nickname: panelist.nickname,
                    accuracyPct: panelist.accuracyPct,
                    vote: panelist.vote,
                    rationale: panelist.rationale,
                  ),
              ],
            ),
          ),
        );
  }
}

/// The fresh panel's verdict and its margin, in the verdict's colour (the
/// mockup's `vd clear` / `vd guilty`).
///
/// Read off the appeal's own case: NOT_GUILTY there is the appellant winning.
/// It used to say "Confirmed 4 of 5" either way, and on an appeal that won,
/// "confirmed" reads as the verdict being confirmed.
class _OutcomeChip extends StatelessWidget {
  const _OutcomeChip({required this.resolved});

  final TribunalResolvedCase resolved;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.appeal.panel;
    final isUpheld = resolved.verdict == .notGuilty;
    final color = isUpheld ? Palette.green : Palette.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isUpheld ? Palette.greenFill16 : Palette.redFill16,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        isUpheld
            ? t.upheldChip(agree: resolved.agree, total: resolved.total)
            : t.rejectedChip(agree: resolved.agree, total: resolved.total),
        style: AppText.statusLabel.copyWith(color: color),
      ),
    );
  }
}

// ---- blocked ----------------------------------------------------------------

/// Why this case cannot be appealed — one sentence per reason.
///
/// Every value gets its own explanation because they are genuinely different
/// answers: "not yet" and "never again" and "you already won" are not the same
/// news, and collapsing them into a single "you can't appeal" would be the
/// screen refusing to say why on the screen whose whole job is saying why.
class _Blocked extends StatelessWidget {
  const _Blocked({required this.reason});

  final AppealBlockReason? reason;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.appeal.blocked;

    final explanation = switch (reason) {
      .notTheAccused => t.notTheAccused,
      .notResolved => t.notResolved,
      .notGuiltyVerdict => t.notGuiltyVerdict,
      .windowClosed => t.windowClosed,
      .alreadyAppealed => t.alreadyAppealed,
      .isAnAppeal => t.isAnAppeal,
      // The server said no without naming a reason. Better a bare "no" than an
      // invented cause the player might act on.
      null => t.title,
    };

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _Hero(
          icon: Icons.lock_outline,
          color: Palette.inkFaint,
          title: t.title,
          body: explanation,
        ),
      ],
    );
  }
}

String _dateTime(DateTime value) =>
    DateFormat.yMMMd(appDateLocale).add_Hm().format(value);
