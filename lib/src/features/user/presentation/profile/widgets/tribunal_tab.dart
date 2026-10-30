import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/dashed_border.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/core/widgets/ring.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/calibration_sheet.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/dossier_panel.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/panelist_row.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/case_game_row.dart';

/// The Tribunal tab: how community moderation works, open cases with the blind
/// moderator vote box, the public verdict archive, and the become-a-moderator
/// rail. Cases and the archive are platform-wide (not per-profile); moderator
/// status is for the signed-in viewer.
class TribunalTab extends StatelessWidget {
  const TribunalTab({super.key, this.initialCaseId});

  /// The archived case to open, from `?case=` — the panel otherwise expands
  /// the newest, so a link to a particular verdict could not reach it.
  final int? initialCaseId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.isNarrowerThan(Breakpoints.laptop);

        final main = Column(
          crossAxisAlignment: .stretch,
          children: [
            const _HowItWorksCard(),
            const SizedBox(height: 18),
            const _OpenCasesCard(),
            const SizedBox(height: 18),
            _VerdictArchiveCard(initialCaseId: initialCaseId),
          ],
        );

        final rail = Column(
          crossAxisAlignment: .stretch,
          children: const [
            _ModeratorRail(),
            SizedBox(height: 18),
            _PanelIntegrityCard(),
          ],
        );

        if (isStacked) {
          return Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [main, const SizedBox(height: 18), rail],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(child: main),
              const SizedBox(width: 22),
              SizedBox(width: 320, child: rail),
            ],
          ),
        );
      },
    );
  }
}

// ---- how it works -----------------------------------------------------------

class _HowItWorksCard extends StatelessWidget {
  const _HowItWorksCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;

    final steps = [
      (t.step1Title, t.step1Body),
      (t.step2Title, t.step2Body),
      (t.step3Title, t.step3Body),
    ];

    return PfCard(
      title: t.howTitle,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cards = [
            for (final (i, step) in steps.indexed)
              _Step(number: i + 1, title: step.$1, body: step.$2),
          ];

          // `.pf-steps`: three equal columns, collapsing to one when they no
          // longer fit. The mockup's 760px media query is on the viewport; this
          // measures the column itself (already narrower by the rail), so the
          // threshold is the width three cards actually need.
          if (constraints.isNarrowerThan(Breakpoints.smallPhone)) {
            return Column(
              crossAxisAlignment: .stretch,
              children: [
                for (final (i, card) in cards.indexed) ...[
                  if (i > 0) const SizedBox(height: 12),
                  card,
                ],
              ],
            );
          }

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: .stretch,
              children: [
                for (final (i, card) in cards.indexed) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: card),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// One `.pf-step` card: a big gold display-font number over the step's title
/// and description.
class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.body});

  final int number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text('$number', style: AppText.h3.copyWith(color: Palette.yellow)),
          const SizedBox(height: 8),
          Text(title, style: AppText.bodyStrong),
          const SizedBox(height: 6),
          Text(
            body,
            style: AppText.caption.copyWith(fontSize: 12.5, height: 1.5),
          ),
        ],
      ),
    );
  }
}

// ---- open cases -------------------------------------------------------------

class _OpenCasesCard extends ConsumerWidget {
  const _OpenCasesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.tribunal;

    return ref
        .watch(openCasesProvider)
        .when(
          loading: () =>
              PfCard(title: t.openTitle, child: const PfCardSpinner()),
          error: (_, _) => PfCard(
            title: t.openTitle,
            child: PfError(
              t.cantLoad,
              onRetry: () => ref.invalidate(openCasesProvider),
            ),
          ),
          data: (cases) {
            if (cases.isEmpty) {
              return PfCard(title: t.openTitle, child: PfMuted(t.noOpenCases));
            }

            return PfCard(
              isPadded: false,
              title: t.openTitle,
              action: Text(
                t.awaitingReview(count: cases.length),
                style: AppText.statusLabel.copyWith(fontSize: 12.5),
              ),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  for (final c in cases) _OpenCaseCard(tribunalCase: c),
                ],
              ),
            );
          },
        );
  }
}

class _OpenCaseCard extends HookConsumerWidget {
  const _OpenCaseCard({required this.tribunalCase});

  final TribunalCase tribunalCase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.tribunal;
    final c = tribunalCase;

    final isVoting = useState(false);
    final isSealing = useState(false);
    final voteError = useState<String?>(null);
    final isDossierOpen = useState(false);
    final choice = useState<VoteChoice?>(null);
    final rationale = useState('');

    final canSeal = choice.value != null && rationale.value.trim().length >= 20;

    // Exactly the server's own precondition: MODERATOR, and while the case is
    // open, holding a vote row on it. `canReview || hasVoted` IS "I have a vote
    // row here", so a 403 from the dossier means the two gates disagree.
    final isModerator =
        ref.watch(moderatorStatusProvider).value?.isModerator ?? false;

    final canSeeDossier = isModerator && (c.canReview || c.hasVoted);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Text(
                '#${c.id}',
                style: AppText.statusLabel.copyWith(fontSize: 12.5),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  c.title,
                  style: AppText.bodyStrong.copyWith(fontSize: 14.5),
                ),
              ),
              if (c.stake != null) _StakePill(stake: c.stake!),
              const SizedBox(width: 10),
              // The clock the mockup leads the deadline with (EG-669): on a row
              // that also carries an id, a title and a stake pill, this is the
              // only thing with a time in it and nothing marked it as one.
              //
              // Flexible, because the icon and its gap are 16px the row did not
              // have to spare: with the id and the pill fixed and the title
              // already taking the slack, a narrow card had nowhere left to put
              // them and overflowed. The deadline is short enough that this
              // never fades in practice; it is the give the row needs rather
              // than a width measured off one viewport.
              const Icon(Icons.schedule, size: 12, color: Palette.inkDim),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  t.closesIn(time: _closesIn(c.closesAt)),
                  style: AppText.caption.copyWith(fontSize: 12.5),
                  maxLines: 1,
                  softWrap: false,
                  overflow: .fade,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // The mockup leads the case body with who is accused, masked — the
          // field has been on the entity the whole time and rendered nowhere,
          // so a reviewer saw evidence attached to nobody.
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: t.accused(nickname: c.accusedMasked),
                  style: AppText.captionStrong.copyWith(fontSize: 13),
                ),
                if (c.evidence case final evidence?)
                  TextSpan(
                    text: ' · $evidence',
                    style: AppText.caption.copyWith(
                      fontSize: 13,
                      color: Palette.ink,
                    ),
                  ),
              ],
            ),
          ),
          // Which question is in front of the panel, before they read a word
          // of the evidence: a re-hearing asks whether a verdict was wrong,
          // which is not what a fresh accusation asks (EG-670).
          if (c.appealOfCaseId case final appealOf?) ...[
            const SizedBox(height: 6),
            Text(
              t.reHearing(id: appealOf),
              style: AppText.captionStrong.copyWith(
                fontSize: 12.5,
                color: Palette.yellow,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _VoteBar(votesIn: c.votesIn, needed: c.votesNeeded),
              ),
              const SizedBox(width: 12),
              Text(
                t.votesIn(votes: c.votesIn, needed: c.votesNeeded),
                style: AppText.captionMedium.copyWith(fontSize: 12.5),
              ),
              const SizedBox(width: 12),
              // Flexible: "Your vote is sealed until the panel completes" is
              // longer than the row has room for on a narrow profile column,
              // and it wraps rather than being cut off.
              Flexible(
                child: _CaseAction(
                  tribunalCase: c,
                  isVoting: isVoting.value,
                  onReview: () => isVoting.value = !isVoting.value,
                ),
              ),
            ],
          ),
          if (canSeeDossier)
            Align(
              alignment: .centerLeft,
              child: TextButton(
                onPressed: () => isDossierOpen.value = !isDossierOpen.value,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: .shrinkWrap,
                ),
                child: Text(
                  isDossierOpen.value ? t.dossierClose : t.dossierOpen,
                  style: AppText.captionStrong.copyWith(color: Palette.yellow),
                ),
              ),
            ),
          // Mounted only once opened, so the request is made by the reviewer
          // who wants it rather than by every card on screen.
          if (canSeeDossier && isDossierOpen.value) DossierPanel(caseId: c.id),
          if (isVoting.value && c.canReview)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _VoteBox(
                caseTitle: c.title,
                statement: c.statement,
                choice: choice.value,
                onChoice: (v) => choice.value = v,
                onRationale: (v) => rationale.value = v,
                canSeal: canSeal,
                isSealing: isSealing.value,
                errorText: voteError.value,
                // The box closes on success and ONLY on success. It used to
                // close on the tap, with castVote fired without await and
                // without catch: a refused vote looked exactly like a sealed
                // one, and twenty characters of rationale went with it.
                onSeal: () async {
                  if (isSealing.value) return;

                  isSealing.value = true;
                  voteError.value = null;

                  try {
                    await ref
                        .read(tribunalActionsProvider.notifier)
                        .castVote(
                          caseId: c.id,
                          choice: choice.value!,
                          rationale: rationale.value.trim(),
                        );

                    isVoting.value = false;
                  } catch (_) {
                    voteError.value = t.voteFailed;
                  } finally {
                    isSealing.value = false;
                  }
                },
                onCancel: () => isVoting.value = false,
              ),
            ),
        ],
      ),
    );
  }
}

class _CaseAction extends StatelessWidget {
  const _CaseAction({
    required this.tribunalCase,
    required this.isVoting,
    required this.onReview,
  });

  final TribunalCase tribunalCase;
  final bool isVoting;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;

    if (tribunalCase.hasVoted) {
      return Text(
        t.voteSealed,
        textAlign: .end,
        style: AppText.captionStrong.copyWith(
          fontSize: 12,
          color: Palette.green,
        ),
      );
    }

    if (tribunalCase.canReview) {
      return GoldButton(
        key: E2eKeys.tribunalReview(tribunalCase.id),
        onPressed: onReview,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          t.reviewCase,
          style: AppText.captionStrong.copyWith(color: Palette.onPrimary),
        ),
      );
    }

    // No Flexible of its own any more: the call site wraps every branch, and
    // two of them writing FlexParentData to the same render object is an
    // assertion, not a layout.
    return Text(
      t.moderatorsOnly,
      textAlign: .end,
      style: AppText.caption.copyWith(fontSize: 12),
    );
  }
}

class _VoteBox extends StatelessWidget {
  const _VoteBox({
    required this.caseTitle,
    required this.statement,
    required this.choice,
    required this.onChoice,
    required this.onRationale,
    required this.canSeal,
    required this.isSealing,
    required this.errorText,
    required this.onSeal,
    required this.onCancel,
  });

  final String caseTitle;

  /// The appellant's own evidence, or null when the server did not send it —
  /// which it does only for a reviewer seated on this panel (EG-572).
  final String? statement;

  final VoteChoice? choice;
  final ValueChanged<VoteChoice> onChoice;
  final ValueChanged<String> onRationale;
  final bool canSeal;
  final bool isSealing;
  final String? errorText;
  final Future<void> Function() onSeal;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;

    // Dashed on the stronger line, as the design draws it
    // (design/profile.css:283): this surface is open only until the vote is
    // sealed, and a solid border reads as a panel that is simply there.
    return DashedBorder(
      color: Palette.lineStrong,
      radius: AppRadii.brMd,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: const BoxDecoration(
          color: Palette.navy1,
          borderRadius: AppRadii.brMd,
        ),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Text(
              t.voteQuestion(type: caseTitle),
              style: AppText.captionStrong.copyWith(fontSize: 13),
            ),
            // The forty characters the appellant was required to write — the
            // whole point of an appeal being a re-hearing rather than a second
            // look at the same file. Absent when this viewer is not on the
            // panel, and then the label goes with it.
            if (statement case final appellant?) ...[
              const SizedBox(height: 10),
              Text(
                t.appellantStatement,
                style: AppText.statusLabel.copyWith(fontSize: 11.5),
              ),
              const SizedBox(height: 4),
              Text(
                appellant,
                style: AppText.caption.copyWith(fontSize: 12.5, height: 1.45),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ChoiceChip(
                  label: t.guilty,
                  isSelected: choice == .guilty,
                  onTap: () => onChoice(.guilty),
                ),
                _ChoiceChip(
                  label: t.notGuilty,
                  isSelected: choice == .notGuilty,
                  onTap: () => onChoice(.notGuilty),
                ),
                _ChoiceChip(
                  label: t.abstain,
                  isSelected: choice == .abstain,
                  onTap: () => onChoice(.abstain),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              onChanged: onRationale,
              minLines: 2,
              maxLines: 4,
              style: AppText.body.copyWith(fontSize: 13),
              decoration: InputDecoration(
                filled: true,
                fillColor: Palette.navy2,
                hintText: t.rationaleHint,
                hintStyle: AppText.caption.copyWith(
                  fontSize: 12,
                  color: Palette.inkFaint,
                ),
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(
                  borderRadius: AppRadii.brMd,
                  borderSide: const BorderSide(color: Palette.line),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                GoldButton(
                  onPressed: canSeal && !isSealing ? onSeal : null,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  child: Text(
                    t.sealMyVote,
                    style: AppText.captionStrong.copyWith(
                      color: Palette.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GhostButton(
                  onPressed: onCancel,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Text(
                    context.t.user.profile.actions.cancel,
                    style: AppText.captionStrong,
                  ),
                ),
              ],
            ),
            if (errorText case final message?) ...[
              const SizedBox(height: 8),
              Text(
                message,
                style: AppText.caption.copyWith(
                  fontSize: 12,
                  color: Palette.red,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              t.blindHint,
              style: AppText.captionFaint.copyWith(fontSize: 11.5, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

// ---- verdict archive --------------------------------------------------------

class _VerdictArchiveCard extends ConsumerWidget {
  const _VerdictArchiveCard({required this.initialCaseId});

  final int? initialCaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.tribunal;

    return ref
        .watch(verdictArchiveProvider)
        .when(
          loading: () =>
              PfCard(title: t.archiveTitle, child: const PfCardSpinner()),
          error: (_, _) => PfCard(
            title: t.archiveTitle,
            child: PfError(
              t.cantLoad,
              onRetry: () => ref.invalidate(verdictArchiveProvider),
            ),
          ),
          data: (page) {
            final cases = page.items;

            if (cases.isEmpty) {
              return PfCard(title: t.archiveTitle, child: PfMuted(t.noArchive));
            }

            return PfCard(
              isPadded: false,
              title: t.archiveTitle,
              action: Text(
                t.last30Days,
                style: AppText.statusLabel.copyWith(fontSize: 12.5),
              ),
              child: _Archive(
                cases: cases,
                hasMore: page.hasMore,
                initialCaseId: initialCaseId,
              ),
            );
          },
        );
  }
}

class _Archive extends HookConsumerWidget {
  const _Archive({
    required this.cases,
    required this.hasMore,
    required this.initialCaseId,
  });

  final List<TribunalResolvedCase> cases;
  final bool hasMore;
  final int? initialCaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.tribunal;

    // The case that was asked for, when the archive holds it; otherwise the
    // newest, which is what a reader arriving with no link expects.
    final expanded = useState<int?>(initialCaseId ?? cases.first.id);

    final isLoading = useState(false);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        for (final c in cases)
          _ResolvedCaseTile(
            resolved: c,
            isExpanded: expanded.value == c.id,
            onToggle: () =>
                expanded.value = expanded.value == c.id ? null : c.id,
          ),
        if (hasMore)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
            child: GhostButton(
              expand: true,
              onPressed: isLoading.value
                  ? null
                  : () async {
                      isLoading.value = true;

                      await ref
                          .read(verdictArchiveProvider.notifier)
                          .loadMore();

                      if (context.mounted) isLoading.value = false;
                    },
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Text(t.archiveLoadMore, style: AppText.captionStrong),
            ),
          ),
      ],
    );
  }
}

class _ResolvedCaseTile extends StatelessWidget {
  const _ResolvedCaseTile({
    required this.resolved,
    required this.isExpanded,
    required this.onToggle,
  });

  final TribunalResolvedCase resolved;
  final bool isExpanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;
    final c = resolved;
    final isGuilty = c.verdict == .guilty;

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              child: Row(
                children: [
                  Text(
                    '#${c.id}',
                    style: AppText.statusLabel.copyWith(fontSize: 12.5),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      mainAxisSize: .min,
                      children: [
                        Wrap(
                          crossAxisAlignment: .center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              c.title,
                              style: AppText.bodyStrong.copyWith(fontSize: 14),
                            ),
                            // The verdict stays on the public record, and so
                            // does the appeal that undid it — or it reads as
                            // one that stood.
                            // The chip said a verdict had been undone without
                            // saying by what. It opens the appeal now, over
                            // the address the router already parses (EG-671).
                            if (c.overturnedAt != null)
                              _OverturnedChip(caseId: c.overturnedByCaseId),
                          ],
                        ),
                        const SizedBox(height: 2),
                        // Who and when: both have always been on the wire and
                        // drawn nowhere, so a row of the public record did not
                        // say what it was a record of.
                        Text(
                          t.archiveDecided(
                            accused: c.accused,
                            // The pattern stays at the call site, as every date in the
                            // app does; the locale is the one shared decision.
                            date: appDate('MMM d, y').format(c.resolvedAt),
                          ),
                          style: AppText.caption.copyWith(fontSize: 12),
                          maxLines: 1,
                          overflow: .ellipsis,
                        ),
                      ],
                    ),
                  ),
                  _VerdictBadge(
                    isGuilty: isGuilty,
                    label: isGuilty ? t.guilty : t.notGuilty,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    t.agreed(agree: c.agree, total: c.total),
                    style: AppText.caption.copyWith(fontSize: 12.5),
                  ),
                  // `total` counts the reviewers who sealed a vote, so a case
                  // the sweeper closed reads "2 of 2" honestly — and a reader
                  // cannot tell it from a panel of two without this (EG-671).
                  if (c.timedOut) ...[
                    const SizedBox(width: 6),
                    Text(
                      t.timedOut,
                      style: AppText.caption.copyWith(
                        fontSize: 12,
                        color: Palette.inkDim,
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: Palette.inkFaint,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  // What the panel actually read. Sent all along and shown
                  // nowhere, so an expanded verdict gave the penalty and not
                  // the case for it.
                  if (c.evidence != null) ...[
                    Text(
                      t.archiveEvidence,
                      style: AppText.statusLabel.copyWith(fontSize: 11.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      c.evidence!,
                      style: AppText.caption.copyWith(
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isGuilty ? Palette.redFill16 : Palette.greenFill16,
                      borderRadius: AppRadii.brMd,
                    ),
                    child: Text(
                      t.outcome(summary: c.penaltySummary),
                      style: AppText.captionStrong.copyWith(
                        fontSize: 12.5,
                        color: isGuilty ? Palette.red : Palette.green,
                      ),
                    ),
                  ),
                  // Where this case came from, when it is an appeal: the
                  // original is the other half of the record (EG-671).
                  if (c.appealOfCaseId case final original?) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: .centerLeft,
                      child: PfCardLink(
                        label: t.archiveReHearing(id: original),
                        onTap: () => context.go(
                          MyProfileTabRoute.tribunalCase(original),
                        ),
                      ),
                    ),
                  ],
                  // The game the consensus was about. The DTO has always been
                  // documented as being for this screen as well as the lockout
                  // one, and only the lockout one drew it (EG-671).
                  if (c.game case final game?) ...[
                    const SizedBox(height: 10),
                    Text(
                      t.archiveGame,
                      style: AppText.statusLabel.copyWith(fontSize: 11.5),
                    ),
                    const SizedBox(height: 4),
                    CaseGameRow(game: game, replayKey: E2eKeys.archiveReplay),
                  ],
                  const SizedBox(height: 10),
                  for (final p in c.panel)
                    PanelistRow(
                      nickname: p.nickname,
                      accuracyPct: p.accuracyPct,
                      vote: p.vote,
                      rationale: p.rationale,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---- become a moderator (rail) ----------------------------------------------

class _ModeratorRail extends ConsumerWidget {
  const _ModeratorRail();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.tribunal;
    final currentUser = ref.watch(currentUserProvider).value;

    if (currentUser == null) {
      return PfCard(title: t.becomeTitle, child: PfMuted(t.signInToModerate));
    }

    return ref
        .watch(moderatorStatusProvider)
        .when(
          loading: () =>
              PfCard(title: t.becomeTitle, child: const PfCardSpinner()),
          error: (_, _) => PfCard(
            title: t.becomeTitle,
            child: PfError(
              t.cantLoad,
              onRetry: () => ref.invalidate(moderatorStatusProvider),
            ),
          ),
          data: (status) => status.isModerator
              ? Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    _ModeratorStatusCard(status: status),
                    // The bond only appears once there is one: a moderator from
                    // before it existed has nothing posted, and an empty card
                    // asking them to retire says nothing useful.
                    ?switch (status.bond) {
                      final bond? when bond.state != null => Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: ModeratorBondCard(bond: bond),
                      ),
                      _ => null,
                    },
                  ],
                )
              : _BecomeModeratorCard(status: status),
        );
  }
}

class _ModeratorStatusCard extends StatelessWidget {
  const _ModeratorStatusCard({required this.status});

  final TribunalModeratorStatus status;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;

    // Null accuracy is the server saying no panel this reviewer sat on has
    // reached a verdict yet (abstains never score either) — not a score of
    // zero. The two must not render the same: a ring drawn empty in the colour
    // of a good score, under "Accuracy 0% over 0 reviewed cases", told somebody
    // accepted an hour ago that they are the bad moderator the card's own rule
    // slashes the bond of (EG-668).
    final accuracy = status.accuracyPct;
    final returnsBondAt = status.bond?.returnAccuracyPct ?? 0;
    final reviewed = status.reviewedCount ?? 0;
    final earned = _money(status.earningsThisMonthUsd ?? 0);

    final stats = switch (accuracy) {
      final scored? => t.moderatorStats(
        accuracy: scored,
        count: reviewed,
        amount: earned,
      ),
      _ when reviewed > 0 => t.moderatorStatsUnscored(
        count: reviewed,
        amount: earned,
      ),
      _ => t.moderatorStatsFresh(amount: earned),
    };

    return PfCard(
      title: t.moderatorStatusTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Ring(
                pct: (accuracy ?? 0) / 100,
                // Against the threshold this very card publishes two lines
                // below, off the bond the server shipped rather than a literal
                // 70: a score that costs the bond must not be drawn in the
                // colour of one that keeps it (EG-672).
                color: switch (accuracy) {
                  null => Palette.inkDim,
                  final scored when scored >= returnsBondAt => Palette.green,
                  _ => Palette.red,
                },
                label: accuracy == null ? '—' : '$accuracy%',
                size: 64,
                stroke: 7,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      t.activeModerator,
                      style: AppText.bodyStrong.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stats,
                      style: AppText.caption.copyWith(
                        fontSize: 12.5,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // The consequence, beside the number it is about (EG-669).
                    // It is on the integrity card and in the bond card too, but
                    // both of those address a candidate — a sitting moderator
                    // looking at their own accuracy saw no rule attached to it.
                    // The percentage rides the bond the server shipped, so the
                    // rule and the settlement cannot drift apart.
                    Text(
                      t.moderatorAccuracyRule(
                        accuracy: status.bond?.returnAccuracyPct ?? 0,
                      ),
                      style: AppText.captionFaint.copyWith(
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BecomeModeratorCard extends ConsumerWidget {
  const _BecomeModeratorCard({required this.status});

  final TribunalModeratorStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.tribunal;
    final e = status.eligibility;

    final bondAmount = _money(e.bondRequiredUsd);

    // All five are live now. The last two were hardcoded false while nothing
    // stood behind them, which left a fully-qualified candidate reading 3/5 —
    // and the three thresholds were English literals ("500+ rated games") while
    // the very same fields decided the tick beside them.
    final reqs = [
      (t.reqGames(count: e.gamesNeed), e.gamesHave >= e.gamesNeed),
      (
        t.reqReputation(score: e.reputationNeed),
        e.reputationHave >= e.reputationNeed,
      ),
      (
        t.reqAge(months: e.accountAgeMonthsNeed),
        e.accountAgeMonthsHave >= e.accountAgeMonthsNeed,
      ),
      (
        // The bar, in the numbers the server is actually configured with —
        // the mockup's own "≥85% of 20" disagrees with them, and a published
        // figure rides the DTO here rather than being restated (EG-674).
        t.reqCalibration(
          pass: e.calibrationPassMark,
          total: e.calibrationQuestions,
        ),
        e.calibrationPassed,
      ),
      (t.reqBond(amount: bondAmount), e.bondHeldUsd >= e.bondRequiredUsd),
    ];

    final done = reqs.where((r) => r.$2).length;

    return PfCard(
      title: t.becomeTitle,
      action: Text(
        t.requirements(done: done, total: reqs.length),
        style: AppText.statusLabel.copyWith(fontSize: 12.5),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final (i, req) in reqs.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: .start,
                children: [
                  _ReqTick(isDone: req.$2, number: i + 1),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      req.$1,
                      style: AppText.caption.copyWith(
                        fontSize: 13,
                        height: 1.4,
                        color: req.$2 ? Palette.ink : Palette.inkDim,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          _BecomeModeratorAction(status: status),
          if (status.calibration?.score != null &&
              !(status.calibration?.passed ?? false)) ...[
            const SizedBox(height: 8),
            Text(
              t.calibrationScore(
                score: status.calibration!.score!,
                total: status.calibration!.questionsAsked,
              ),
              style: AppText.caption.copyWith(color: Palette.inkDim),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            // Interpolated from the DTO rather than restated: config and
            // published sentence drifting apart is a failure this codebase has
            // already had once.
            t.becomeNote(
              amount: bondAmount,
              accuracy: status.bond?.returnAccuracyPct ?? 0,
            ),
            style: AppText.captionFaint.copyWith(fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }
}

/// The one button on the become-a-moderator rail, staged.
///
/// It always says what pressing it does. A single "Take the calibration test"
/// that actually granted the role — which is what shipped — is the failure this
/// replaces: the label promised a test that did not exist, and the button did
/// something else entirely.
class _BecomeModeratorAction extends HookConsumerWidget {
  const _BecomeModeratorAction({required this.status});

  final TribunalModeratorStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.tribunal;
    final e = status.eligibility;
    final isBusy = useState(false);
    final error = useState<String?>(null);

    final retakeAt = status.calibration?.retakeAvailableAt;
    final isInCooldown =
        !e.calibrationPassed &&
        retakeAt != null &&
        retakeAt.isAfter(DateTime.now());

    Future<void> run(Future<void> Function() action) async {
      isBusy.value = true;
      error.value = null;

      try {
        await action();
      } on CalibrationNoCasesException {
        error.value = t.calibrationNoCases;
      } on BondInsufficientFundsException {
        error.value = t.bondNoFunds;
      } catch (_) {
        error.value = t.calibrationCantStart;
      } finally {
        isBusy.value = false;
      }
    }

    Future<void> startCalibration() => run(() async {
      final session = await ref
          .read(tribunalActionsProvider.notifier)
          .startCalibration();

      if (!context.mounted) return;

      await showCalibrationSheet(context, session: session);
    });

    final (label, onPressed) = switch (status) {
      _ when !e.meetsBaseline => (t.notYetEligible, null),
      _ when isInCooldown => (
        t.retakeAvailable(date: _shortDate(retakeAt)),
        null,
      ),
      _ when !e.calibrationPassed => (t.takeCalibration, startCalibration),
      _ when e.bondHeldUsd < e.bondRequiredUsd => (
        t.postBond(amount: _money(e.bondRequiredUsd)),
        () => run(ref.read(tribunalActionsProvider.notifier).postBond),
      ),
      _ => (
        t.becomeModerator,
        () => run(ref.read(tribunalActionsProvider.notifier).becomeModerator),
      ),
    };

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        GoldButton(
          onPressed: isBusy.value ? null : onPressed,
          child: Text(
            label,
            style: AppText.captionStrong.copyWith(color: Palette.onPrimary),
          ),
        ),
        if (error.value != null) ...[
          const SizedBox(height: 8),
          Text(
            error.value!,
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ],
      ],
    );
  }
}

/// The bond, once it is posted: what is held, and the rule for getting it back.
class ModeratorBondCard extends HookConsumerWidget {
  const ModeratorBondCard({super.key, required this.bond});

  final ModeratorBond bond;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.tribunal;
    final isBusy = useState(false);
    final error = useState<String?>(null);

    final stateLabel = switch (bond.state) {
      .held => t.bondHeld(amount: _money(bond.heldUsd)),
      .returned => t.bondReturned,
      .slashed => t.bondSlashed,
      _ => t.bondNotPosted,
    };

    Future<void> retire() async {
      isBusy.value = true;
      error.value = null;

      try {
        await ref.read(tribunalActionsProvider.notifier).retireAsModerator();
      } catch (_) {
        // The one refusal worth naming: retiring mid-panel is exactly how a
        // case runs out its clock.
        error.value = t.retireBlocked;
      } finally {
        isBusy.value = false;
      }
    }

    return PfCard(
      title: t.bondTitle,
      action: Text(
        stateLabel,
        style: AppText.statusLabel.copyWith(fontSize: 12.5),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(
            t.bondRule(accuracy: bond.returnAccuracyPct),
            style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.5),
          ),
          if (bond.state == ModeratorBondState.held) ...[
            const SizedBox(height: 12),
            GhostButton(
              onPressed: isBusy.value ? null : retire,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Text(t.retire, style: AppText.captionStrong),
            ),
          ],
          if (error.value != null) ...[
            const SizedBox(height: 8),
            Text(
              error.value!,
              style: AppText.caption.copyWith(color: Palette.red),
            ),
          ],
        ],
      ),
    );
  }
}

/// Whole dollars when there are no cents to show, which the published copy
/// ("$20") assumes.
String _money(double amount) => amount == amount.roundToDouble()
    ? '\$${amount.round()}'
    : '\$${amount.toStringAsFixed(2)}';

String _shortDate(DateTime at) =>
    '${at.day.toString().padLeft(2, '0')}.${at.month.toString().padLeft(2, '0')}.${at.year}';

class _PanelIntegrityCard extends StatelessWidget {
  const _PanelIntegrityCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;

    final points = [t.panel1, t.panel2, t.panel3, t.panel4];

    return PfCard(
      title: t.panelTitle,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          for (final p in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: .start,
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 16,
                    color: Palette.green,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      p,
                      style: AppText.caption.copyWith(
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---- small parts ------------------------------------------------------------

String _closesIn(DateTime closesAt) {
  final left = closesAt.difference(DateTime.now());

  if (left.isNegative) return '0 h';

  if (left.inDays >= 1) return '${left.inDays} d';

  if (left.inHours >= 1) return '${left.inHours} h';

  return '${left.inMinutes} m';
}

class _ReqTick extends StatelessWidget {
  const _ReqTick({required this.isDone, required this.number});

  final bool isDone;
  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isDone ? Palette.greenFill16 : Palette.yellowFill16,
        shape: .circle,
      ),
      child: isDone
          ? const Icon(Icons.check, size: 12, color: Palette.green)
          : Text(
              '$number',
              style: AppText.badge.copyWith(
                color: Palette.yellow,
                fontSize: 10.5,
              ),
            ),
    );
  }
}

class _StakePill extends StatelessWidget {
  const _StakePill({required this.stake});

  final double stake;

  @override
  Widget build(BuildContext context) {
    final amount = stake == stake.roundToDouble()
        ? stake.toStringAsFixed(0)
        : stake.toStringAsFixed(2);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: const BoxDecoration(
        color: Palette.yellowFill12,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        '${context.t.user.profile.tribunal.stakeLabel} \$$amount',
        style: AppText.pill.copyWith(fontSize: 10.5),
      ),
    );
  }
}

class _VoteBar extends StatelessWidget {
  const _VoteBar({required this.votesIn, required this.needed});

  final int votesIn;
  final int needed;

  @override
  Widget build(BuildContext context) {
    final fraction = needed == 0 ? 0.0 : (votesIn / needed).clamp(0.0, 1.0);

    // The mockup fills this sideways with the amber ramp
    // (design/profile.css:251); a LinearProgressIndicator can only take one
    // flat colour, so the fill is a fraction of the track's own width.
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: ColoredBox(
        color: Palette.navy1,
        child: SizedBox(
          height: 6,
          // Stretch, because a childless box in a row is zero-height.
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              Expanded(
                flex: (fraction * 1000).round(),
                child: const DecoratedBox(
                  decoration: BoxDecoration(gradient: amberBarGradient),
                ),
              ),
              // No Expanded with flex 0: a full bar leaves nothing to space.
              if (fraction < 1)
                Expanded(
                  flex: ((1 - fraction) * 1000).round(),
                  child: const SizedBox(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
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

class _OverturnedChip extends StatelessWidget {
  const _OverturnedChip({required this.caseId});

  /// The appeal that overturned the verdict, when the server named it. Null
  /// on an older row, and then the chip is a mark rather than a link — never a
  /// link that leads nowhere.
  final int? caseId;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: const BoxDecoration(
        color: Palette.yellowFill16,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        context.t.user.profile.tribunal.overturned,
        style: AppText.pill.copyWith(fontSize: 11, color: Palette.yellow),
      ),
    );

    if (caseId case final appeal?) {
      return InkWell(
        onTap: () => context.go(MyProfileTabRoute.tribunalCase(appeal)),
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        child: chip,
      );
    }

    return chip;
  }
}

class _VerdictBadge extends StatelessWidget {
  const _VerdictBadge({required this.isGuilty, required this.label});

  final bool isGuilty;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(
        color: isGuilty ? Palette.redFill16 : Palette.greenFill16,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        label,
        style: AppText.pill.copyWith(
          fontSize: 11,
          color: isGuilty ? Palette.red : Palette.green,
        ),
      ),
    );
  }
}
