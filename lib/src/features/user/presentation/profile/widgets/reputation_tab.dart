import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/application/reputation_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_chart.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/reputation_ring.dart';

/// The Reputation tab: a score dial with the trust-score explainer and trend,
/// the reputation event history, a "what moves the score" rules table, a bands
/// ladder and a due-process card linking to the Tribunal. Real per-user data
/// (score, trend, history) comes from the backend; bands and the rules table
/// are static reference content. Falls back to demo data when [userId] is null.
class ReputationTab extends ConsumerWidget {
  const ReputationTab({
    super.key,
    required this.user,
    required this.userId,
    required this.isOwn,
    required this.onSelectTab,
  });

  final ProfileUser user;
  final int? userId;
  final bool isOwn;
  final ValueChanged<String> onSelectTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = userId;

    if (id == null) {
      return _ReputationView(
        reputation: demoReputation(isOwn ? repHistoryMe : repHistoryThem),
        events: isOwn ? repEventsMe : repEventsThem,
        userId: null,
        isOwn: isOwn,
        onSelectTab: onSelectTab,
      );
    }

    return ref
        .watch(reputationProvider(id))
        .when(
          data: (reputation) => _ReputationView(
            reputation: reputation,
            events: null,
            userId: id,
            isOwn: isOwn,
            onSelectTab: onSelectTab,
          ),
          loading: () => const _Status(child: _Spinner()),
          error: (_, _) => _Status(
            child: Text(
              context.t.user.profile.reputation.cantLoad,
              style: AppText.bodyBold.copyWith(color: Palette.inkDim),
            ),
          ),
        );
  }
}

/// The two-column layout once a [Reputation] is available. [events] is passed
/// directly for the demo path; when null the history card loads them itself.
class _ReputationView extends StatelessWidget {
  const _ReputationView({
    required this.reputation,
    required this.events,
    required this.userId,
    required this.isOwn,
    required this.onSelectTab,
  });

  final Reputation reputation;
  final List<ReputationEvent>? events;
  final int? userId;
  final bool isOwn;
  final ValueChanged<String> onSelectTab;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.maxWidth <= 980;

        final main = Column(
          crossAxisAlignment: .stretch,
          children: [
            _ReputationCard(reputation: reputation, isOwn: isOwn),
            const SizedBox(height: 18),
            _HistoryCard(events: events, userId: userId, isOwn: isOwn),
            const SizedBox(height: 18),
            const _RulesCard(),
          ],
        );

        final rail = Column(
          crossAxisAlignment: .stretch,
          children: [
            _BandsCard(score: reputation.score),
            const SizedBox(height: 18),
            _DueProcessCard(onOpenTribunal: () => onSelectTab('tribunal')),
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

// ---- reputation card (dial + explainer + trend) -----------------------------

class _ReputationCard extends StatelessWidget {
  const _ReputationCard({required this.reputation, required this.isOwn});

  final Reputation reputation;
  final bool isOwn;

  @override
  Widget build(BuildContext context) {
    final rep = context.t.user.profile.reputation;
    final band = repBandFor(reputation.score);

    return PfCard(
      isPadded: false,
      title: rep.title,
      action: isOwn ? null : const _ReportPlayerLink(),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
            child: LayoutBuilder(
              builder: (context, c) {
                final dial = Ring(
                  pct: reputation.score / 100,
                  color: band.color,
                  label: '${reputation.score}',
                );

                final blurb = _Explainer(band: band);

                if (c.maxWidth < 460) {
                  return Column(
                    children: [dial, const SizedBox(height: 18), blurb],
                  );
                }

                return Row(
                  crossAxisAlignment: .center,
                  children: [
                    dial,
                    const SizedBox(width: 24),
                    Expanded(child: blurb),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
            child: _TrendChart(trend: reputation.trend, color: band.color),
          ),
        ],
      ),
    );
  }
}

class _Explainer extends StatelessWidget {
  const _Explainer({required this.band});

  final RepBand band;

  @override
  Widget build(BuildContext context) {
    final rep = context.t.user.profile.reputation;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(
          rep.description,
          style: AppText.bodyDim.copyWith(fontSize: 14, height: 1.55),
        ),
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
            style: AppText.bodyDim.copyWith(fontSize: 14, height: 1.5),
            children: [
              TextSpan(text: '${rep.currentBandLabel} '),
              TextSpan(
                text: band.label,
                style: AppText.bodyStrong.copyWith(color: band.color),
              ),
              TextSpan(text: ' — ${band.perks.toLowerCase()}.'),
            ],
          ),
        ),
      ],
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.trend, required this.color});

  final List<ReputationTrendPoint> trend;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final List<ChartSeries> series = [
      (
        name: 'reputation',
        color: color,
        data: [for (final p in trend) p.score],
        isDashed: false,
      ),
    ];

    final dates = trend.map((p) => DateFormat('MMM').format(p.at)).toList();

    return RatingChart(series: series, dates: dates, height: 140, hasArea: true);
  }
}

class _ReportPlayerLink extends StatelessWidget {
  const _ReportPlayerLink();

  @override
  Widget build(BuildContext context) {
    final rep = context.t.user.profile.reputation;

    return GestureDetector(
      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(rep.reportedSnack)),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.flag_outlined, size: 14, color: Palette.red),
          const SizedBox(width: 6),
          Text(
            rep.reportPlayer,
            style: AppText.captionStrong.copyWith(color: Palette.red),
          ),
        ],
      ),
    );
  }
}

// ---- history ----------------------------------------------------------------

class _HistoryCard extends ConsumerWidget {
  const _HistoryCard({
    required this.events,
    required this.userId,
    required this.isOwn,
  });

  final List<ReputationEvent>? events;
  final int? userId;
  final bool isOwn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rep = context.t.user.profile.reputation;
    final title = isOwn ? rep.historyTitleOwn : rep.historyTitlePublic;

    final passed = events;

    if (passed != null) {
      return _HistoryList(title: title, events: passed);
    }

    return ref
        .watch(reputationEventsProvider(userId!))
        .when(
          data: (list) => _HistoryList(title: title, events: list),
          loading: () => PfCard(
            title: title,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: _Spinner()),
            ),
          ),
          error: (_, _) => PfCard(
            title: title,
            child: _Muted(rep.historyCantLoad),
          ),
        );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({required this.title, required this.events});

  final String title;
  final List<ReputationEvent> events;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return PfCard(
        title: title,
        child: _Muted(context.t.user.profile.reputation.historyEmpty),
      );
    }

    return PfCard(
      isPadded: false,
      title: title,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [for (final e in events) _EventRow(event: e)],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});

  final ReputationEvent event;

  @override
  Widget build(BuildContext context) {
    final rep = context.t.user.profile.reputation;
    final isGain = event.delta > 0;

    final sourceLabel = switch (event.source) {
      .auto => rep.sourceAuto,
      .tribunal => rep.sourceTribunal,
      .system => rep.sourceSystem,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              DateFormat('MMM d, yyyy').format(event.createdAt),
              style: AppText.caption.copyWith(fontSize: 12.5),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: .center,
              children: [
                Text(event.reason, style: AppText.caption.copyWith(fontSize: 13.5, color: Palette.ink)),
                if (event.caseId != null)
                  _Tag(
                    text: rep.caseRef(id: event.caseId!),
                    color: Palette.yellow,
                  ),
                _Tag(text: sourceLabel, color: Palette.inkFaint),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            isGain ? '+${event.delta}' : '${event.delta}',
            style: AppText.bodyStrong.copyWith(
              color: isGain ? Palette.green : Palette.red,
            ),
          ),
        ],
      ),
    );
  }
}

// ---- rules table ------------------------------------------------------------

class _RulesCard extends StatelessWidget {
  const _RulesCard();

  @override
  Widget build(BuildContext context) {
    final rep = context.t.user.profile.reputation;

    return PfCard(
      isPadded: false,
      title: rep.rulesTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          _RuleRow(
            action: rep.ruleColAction,
            score: rep.ruleColScore,
            who: rep.ruleColWho,
            note: rep.ruleColDetails,
            isHeader: true,
          ),
          for (final r in repRules)
            _RuleRow(
              action: r.label,
              score: r.delta,
              who: r.who,
              note: r.note,
              isPenalty: r.kind == .penalty,
            ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.action,
    required this.score,
    required this.who,
    required this.note,
    this.isHeader = false,
    this.isPenalty = false,
  });

  final String action;
  final String score;
  final String who;
  final String note;
  final bool isHeader;
  final bool isPenalty;

  @override
  Widget build(BuildContext context) {
    final labelStyle = isHeader
        ? AppText.statusLabel.copyWith(fontSize: 11.5)
        : AppText.captionStrong.copyWith(fontSize: 13);

    final scoreStyle = isHeader
        ? AppText.statusLabel.copyWith(fontSize: 11.5)
        : AppText.bodyStrong.copyWith(
            fontSize: 13,
            color: isPenalty ? Palette.red : Palette.green,
          );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(flex: 5, child: Text(action, style: labelStyle)),
          const SizedBox(width: 10),
          Expanded(flex: 3, child: Text(score, style: scoreStyle)),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: Text(
              who,
              style: isHeader
                  ? AppText.statusLabel.copyWith(fontSize: 11.5)
                  : AppText.caption.copyWith(fontSize: 12.5),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 8,
            child: Text(
              note,
              style: isHeader
                  ? AppText.statusLabel.copyWith(fontSize: 11.5)
                  : AppText.caption.copyWith(fontSize: 12.5, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

// ---- rail: bands ladder + due process ---------------------------------------

class _BandsCard extends StatelessWidget {
  const _BandsCard({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final current = repBandFor(score);

    return PfCard(
      title: context.t.user.profile.reputation.bandsTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final (i, b) in repBands.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _BandRow(
                band: b,
                range: _range(i),
                isCurrent: b.label == current.label,
              ),
            ),
        ],
      ),
    );
  }

  String _range(int i) {
    final min = repBands[i].min;

    if (i == 0) return '$min–100';

    return '$min–${repBands[i - 1].min - 1}';
  }
}

class _BandRow extends StatelessWidget {
  const _BandRow({
    required this.band,
    required this.range,
    required this.isCurrent,
  });

  final RepBand band;
  final String range;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isCurrent ? Palette.navy3 : null,
        borderRadius: AppRadii.brMd,
        border: Border.all(
          color: isCurrent ? Palette.lineStrong : Palette.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: band.color, shape: .circle),
              ),
              const SizedBox(width: 8),
              Text(band.label, style: AppText.bodyStrong.copyWith(fontSize: 13.5)),
              const Spacer(),
              Text(range, style: AppText.captionMedium.copyWith(fontSize: 12.5)),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            band.perks,
            style: AppText.caption.copyWith(fontSize: 12.5, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _DueProcessCard extends StatelessWidget {
  const _DueProcessCard({required this.onOpenTribunal});

  final VoidCallback onOpenTribunal;

  @override
  Widget build(BuildContext context) {
    final rep = context.t.user.profile.reputation;

    final steps = [rep.due1, rep.due2, rep.due3, rep.due4];

    return PfCard(
      title: rep.dueTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final (i, s) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: .start,
                children: [
                  _StepBadge(number: i + 1),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      s,
                      style: AppText.caption.copyWith(
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          OutlinedButton(
            onPressed: onOpenTribunal,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Palette.lineStrong),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: Text(
              rep.openTribunal,
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.number});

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

// ---- small parts ------------------------------------------------------------

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.statusLabel.copyWith(fontSize: 11, color: color),
    );
  }
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(text, style: AppText.bodyBold.copyWith(color: Palette.inkDim)),
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 26,
      height: 26,
      child: CircularProgressIndicator(strokeWidth: 2.4, color: Palette.yellow),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Center(child: child),
    );
  }
}
