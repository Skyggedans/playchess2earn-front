import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/ring.dart';

/// The Tribunal tab: how community moderation works, open cases with the blind
/// moderator vote box, the public verdict archive, and the become-a-moderator
/// rail. Cases and the archive are platform-wide (not per-profile); moderator
/// status is for the signed-in viewer.
class TribunalTab extends StatelessWidget {
  const TribunalTab({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.maxWidth <= 980;

        final main = Column(
          crossAxisAlignment: .stretch,
          children: const [
            _HowItWorksCard(),
            SizedBox(height: 18),
            _OpenCasesCard(),
            SizedBox(height: 18),
            _VerdictArchiveCard(),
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
          if (constraints.maxWidth < 600) {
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
          error: (_, _) =>
              PfCard(title: t.openTitle, child: PfMuted(t.cantLoad)),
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
    final choice = useState<VoteChoice?>(null);
    final rationale = useState('');

    final canSeal = choice.value != null && rationale.value.trim().length >= 20;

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
              Text(
                t.closesIn(time: _closesIn(c.closesAt)),
                style: AppText.caption.copyWith(fontSize: 12.5),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (c.evidence != null)
            Text(
              c.evidence!,
              style: AppText.caption.copyWith(fontSize: 13, color: Palette.ink),
            ),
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
              _CaseAction(
                tribunalCase: c,
                isVoting: isVoting.value,
                onReview: () => isVoting.value = !isVoting.value,
              ),
            ],
          ),
          if (isVoting.value && c.canReview)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _VoteBox(
                caseTitle: c.title,
                choice: choice.value,
                onChoice: (v) => choice.value = v,
                onRationale: (v) => rationale.value = v,
                canSeal: canSeal,
                onSeal: () {
                  ref
                      .read(tribunalActionsProvider.notifier)
                      .castVote(
                        caseId: c.id,
                        choice: choice.value!,
                        rationale: rationale.value.trim(),
                      );
                  isVoting.value = false;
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
        style: AppText.captionStrong.copyWith(
          fontSize: 12,
          color: Palette.green,
        ),
      );
    }

    if (tribunalCase.canReview) {
      return GoldButton(
        onPressed: onReview,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          t.reviewCase,
          style: AppText.captionStrong.copyWith(color: Palette.onPrimary),
        ),
      );
    }

    return Flexible(
      child: Text(
        t.moderatorsOnly,
        textAlign: .end,
        style: AppText.caption.copyWith(fontSize: 12),
      ),
    );
  }
}

class _VoteBox extends StatelessWidget {
  const _VoteBox({
    required this.caseTitle,
    required this.choice,
    required this.onChoice,
    required this.onRationale,
    required this.canSeal,
    required this.onSeal,
    required this.onCancel,
  });

  final String caseTitle;
  final VoteChoice? choice;
  final ValueChanged<VoteChoice> onChoice;
  final ValueChanged<String> onRationale;
  final bool canSeal;
  final VoidCallback onSeal;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(
            t.voteQuestion(type: caseTitle),
            style: AppText.captionStrong.copyWith(fontSize: 13),
          ),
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
                onPressed: canSeal ? onSeal : null,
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
          const SizedBox(height: 8),
          Text(
            t.blindHint,
            style: AppText.captionFaint.copyWith(fontSize: 11.5, height: 1.4),
          ),
        ],
      ),
    );
  }
}

// ---- verdict archive --------------------------------------------------------

class _VerdictArchiveCard extends ConsumerWidget {
  const _VerdictArchiveCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.tribunal;

    return ref
        .watch(verdictArchiveProvider)
        .when(
          loading: () =>
              PfCard(title: t.archiveTitle, child: const PfCardSpinner()),
          error: (_, _) =>
              PfCard(title: t.archiveTitle, child: PfMuted(t.cantLoad)),
          data: (cases) {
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
              child: _Archive(cases: cases),
            );
          },
        );
  }
}

class _Archive extends HookWidget {
  const _Archive({required this.cases});

  final List<TribunalResolvedCase> cases;

  @override
  Widget build(BuildContext context) {
    final expanded = useState<int?>(cases.first.id);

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
                    child: Text(
                      c.title,
                      style: AppText.bodyStrong.copyWith(fontSize: 14),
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
                  const SizedBox(height: 10),
                  for (final p in c.panel) _Panelist(panelist: p),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Panelist extends StatelessWidget {
  const _Panelist({required this.panelist});

  final TribunalPanelist panelist;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;
    final p = panelist;
    final isGuilty = p.vote == .guilty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          TileAvatar(name: p.nickname, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        p.nickname,
                        overflow: .ellipsis,
                        style: AppText.bodyStrong.copyWith(fontSize: 13),
                      ),
                    ),
                    if (p.accuracyPct != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        t.accuracy(pct: p.accuracyPct!),
                        style: AppText.captionFaint.copyWith(fontSize: 11.5),
                      ),
                    ],
                    const SizedBox(width: 8),
                    _VoteChip(
                      isGuilty: isGuilty,
                      label: isGuilty ? t.guilty : t.notGuilty,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '"${p.rationale}"',
                  style: AppText.caption.copyWith(fontSize: 12.5, height: 1.45),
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
          error: (_, _) =>
              PfCard(title: t.becomeTitle, child: PfMuted(t.cantLoad)),
          data: (status) => status.isModerator
              ? _ModeratorStatusCard(status: status)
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
    final accuracy = status.accuracyPct ?? 0;

    return PfCard(
      title: t.moderatorStatusTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Ring(
                pct: accuracy / 100,
                color: Palette.green,
                label: '$accuracy%',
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
                      t.moderatorStats(
                        accuracy: accuracy,
                        count: status.reviewedCount ?? 0,
                      ),
                      style: AppText.caption.copyWith(
                        fontSize: 12.5,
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

    // Three live requirements from the backend + two informational (money-gated).
    final reqs = [
      (t.reqGames, e.gamesHave >= e.gamesNeed),
      (t.reqReputation, e.reputationHave >= e.reputationNeed),
      (t.reqAge, e.accountAgeMonthsHave >= e.accountAgeMonthsNeed),
      (t.reqCalibration, false),
      (t.reqBond, false),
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
          GoldButton(
            onPressed: e.meetsAll
                ? () => ref
                      .read(tribunalActionsProvider.notifier)
                      .becomeModerator()
                : null,
            child: Text(
              t.takeCalibration,
              style: AppText.captionStrong.copyWith(color: Palette.onPrimary),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            t.becomeNote,
            style: AppText.captionFaint.copyWith(fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }
}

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

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: fraction,
        minHeight: 6,
        backgroundColor: Palette.navy1,
        valueColor: const AlwaysStoppedAnimation(Palette.yellow),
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

class _VoteChip extends StatelessWidget {
  const _VoteChip({required this.isGuilty, required this.label});

  final bool isGuilty;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: AppText.statusLabel.copyWith(
        fontSize: 10.5,
        color: isGuilty ? Palette.red : Palette.green,
      ),
    );
  }
}
