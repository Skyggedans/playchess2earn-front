import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/core/widgets/ring.dart';
import 'package:playchess2earn/src/features/user/application/reputation_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/dialogs/report_player_dialog.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/reputation_band_ui.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/reputation_rules.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/due_process_card.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/trend_line_chart.dart';

/// The Reputation tab: a score dial with the trust-score explainer and trend,
/// the reputation event history, a "what moves the score" rules table, a bands
/// ladder and a due-process card linking to the Tribunal. Real per-user data
/// (score, trend, history) comes from the backend; bands and the rules table
/// are static reference content.
class ReputationTab extends ConsumerWidget {
  const ReputationTab({
    super.key,
    required this.userId,
    required this.isOwn,
    required this.onSelectTab,
    this.nickname,
  });

  final int userId;
  final bool isOwn;
  final ValueChanged<String> onSelectTab;

  /// Whose profile it is — what a report from the Reputation card names. The
  /// card offers no report without it, and never on one's own profile.
  final String? nickname;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(reputationProvider(userId))
        .when(
          data: (reputation) => _ReputationView(
            reputation: reputation,
            userId: userId,
            isOwn: isOwn,
            onSelectTab: onSelectTab,
            reportedNickname: isOwn ? null : nickname,
          ),
          loading: () => const _Status(child: PfSpinner()),
          error: (_, _) => _Status(
            child: Text(
              context.t.user.profile.reputation.cantLoad,
              style: AppText.bodyBold.copyWith(color: Palette.inkDim),
            ),
          ),
        );
  }
}

/// The two-column layout once a [Reputation] is available.
class _ReputationView extends StatelessWidget {
  const _ReputationView({
    required this.reputation,
    required this.userId,
    required this.isOwn,
    required this.onSelectTab,
    required this.reportedNickname,
  });

  final Reputation reputation;
  final int userId;
  final bool isOwn;
  final ValueChanged<String> onSelectTab;
  final String? reportedNickname;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.isNarrowerThan(Breakpoints.laptop);

        final main = Column(
          crossAxisAlignment: .stretch,
          children: [
            // Own profile only, and only when something is actually limited.
            // A visitor reading somebody else's page is not the person under
            // the restriction, and telling them about it would be gossip.
            ?switch (isOwn &&
                reputation.band.isAtOrBelow(ReputationBand.warning)) {
              true => Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: _RestrictionBanner(reputation: reputation),
              ),
              false => null,
            },
            _ReputationCard(
              reputation: reputation,
              reportedNickname: reportedNickname,
            ),
            const SizedBox(height: 18),
            _HistoryCard(userId: userId, isOwn: isOwn),
            const SizedBox(height: 18),
            const _RulesCard(),
          ],
        );

        final rail = Column(
          crossAxisAlignment: .stretch,
          children: [
            _BandsCard(band: reputation.band),
            const SizedBox(height: 18),
            DueProcessCard(
              action: OutlinedButton(
                onPressed: () => onSelectTab('tribunal'),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Palette.lineStrong),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  context.t.user.profile.reputation.openTribunal,
                  style: AppText.captionStrong.copyWith(color: Palette.yellow),
                ),
              ),
            ),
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

/// "⚑ Report player", in red — the header menu's report, one tap nearer.
class _ReportLink extends StatelessWidget {
  const _ReportLink({required this.nickname});

  final String nickname;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => showReportPlayerDialog(context, nickname: nickname),
      style: TextButton.styleFrom(
        tapTargetSize: .shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: Size.zero,
        foregroundColor: Palette.red,
      ),
      icon: const Icon(Icons.flag_outlined, size: 14),
      label: Text(
        context.t.user.profile.actions.report,
        style: AppText.captionStrong.copyWith(color: Palette.red),
      ),
    );
  }
}

class _ReputationCard extends StatelessWidget {
  const _ReputationCard({
    required this.reputation,
    required this.reportedNickname,
  });

  final Reputation reputation;

  /// Somebody else's nickname, on their profile: the header then offers the
  /// report the ⋯ menu files (design/profile-rep.jsx:37).
  final String? reportedNickname;

  @override
  Widget build(BuildContext context) {
    final rep = context.t.user.profile.reputation;
    final band = reputation.band;
    final nickname = reportedNickname;

    return PfCard(
      isPadded: false,
      title: rep.title,
      action: nickname == null ? null : _ReportLink(nickname: nickname),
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

                if (c.isNarrowerThan(Breakpoints.tinyPhone)) {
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

  final ReputationBand band;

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
                text: band.label(context),
                style: AppText.bodyStrong.copyWith(color: band.color),
              ),
              TextSpan(text: ' — ${band.perks(context).toLowerCase()}.'),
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
    final List<TrendSeries> series = [
      (
        name: 'reputation',
        color: color,
        data: [for (final p in trend) p.score],
        isDashed: false,
      ),
    ];

    final dates = trend.map((p) => appDate('MMM').format(p.at)).toList();

    return TrendLineChart(
      series: series,
      dates: dates,
      height: 140,
      hasArea: true,
    );
  }
}

// ---- history ----------------------------------------------------------------

class _HistoryCard extends ConsumerWidget {
  const _HistoryCard({required this.userId, required this.isOwn});

  final int userId;
  final bool isOwn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rep = context.t.user.profile.reputation;
    final title = isOwn ? rep.historyTitleOwn : rep.historyTitlePublic;

    return ref
        .watch(reputationEventsProvider(userId))
        .when(
          data: (list) => _HistoryList(title: title, events: list),
          loading: () => PfCard(title: title, child: const PfCardSpinner()),
          error: (_, _) =>
              PfCard(title: title, child: PfMuted(rep.historyCantLoad)),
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
        child: PfMuted(context.t.user.profile.reputation.historyEmpty),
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
              appDate('MMM d, yyyy').format(event.createdAt),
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
                Text(
                  event.reason,
                  style: AppText.caption.copyWith(
                    fontSize: 13.5,
                    color: Palette.ink,
                  ),
                ),
                // The case the event names, as the address the archive has
                // always been able to open — the mockup marks this very tag
                // clickable, and it was a static label (EG-673).
                if (event.caseId case final caseId?)
                  _CaseTag(
                    caseId: caseId,
                    text: rep.caseRef(id: caseId),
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
  const _BandsCard({required this.band});

  /// The band the backend derived — the same value [_ReputationCard] renders.
  final ReputationBand band;

  @override
  Widget build(BuildContext context) {
    return PfCard(
      title: context.t.user.profile.reputation.bandsTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final (i, b) in ReputationBand.values.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _BandRow(band: b, range: _range(i), isCurrent: b == band),
            ),
        ],
      ),
    );
  }

  String _range(int i) {
    final min = ReputationBand.values[i].min;

    if (i == 0) return '$min–100';

    return '$min–${ReputationBand.values[i - 1].min - 1}';
  }
}

class _BandRow extends StatelessWidget {
  const _BandRow({
    required this.band,
    required this.range,
    required this.isCurrent,
  });

  final ReputationBand band;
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
              Text(
                band.label(context),
                style: AppText.bodyStrong.copyWith(fontSize: 13.5),
              ),
              const Spacer(),
              Text(
                range,
                style: AppText.captionMedium.copyWith(fontSize: 12.5),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            band.perks(context),
            style: AppText.caption.copyWith(fontSize: 12.5, height: 1.45),
          ),
        ],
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

class _CaseTag extends StatelessWidget {
  const _CaseTag({required this.caseId, required this.text});

  final int caseId;
  final String text;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.go(MyProfileTabRoute.tribunalCase(caseId)),
      borderRadius: AppRadii.brSm,
      child: Padding(
        // Room for the hand to land on, without moving the row: the tag sits
        // in a Wrap with the source label beside it.
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Text(
          text,
          style: AppText.statusLabel.copyWith(
            fontSize: 11,
            color: Palette.yellow,
            decoration: .underline,
            decorationColor: Palette.yellow,
          ),
        ),
      ),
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

/// What a low band actually costs, on the page of the person it costs it.
///
/// The band ladder in the rail lists every tier's perks as a reference table.
/// This says "these are the limits you are under right now", which is a
/// different sentence and the only one somebody in the warning band needs.
///
/// It states the recovery too. A restriction with no way out reads as a
/// punishment; this one lifts itself as the score climbs, and saying so is the
/// difference between a limit and a sentence.
class _RestrictionBanner extends StatelessWidget {
  const _RestrictionBanner({required this.reputation});

  final Reputation reputation;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.reputation;
    final band = reputation.band;
    final color = band.color;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppRadii.brLg,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 17, color: color),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  band.isAtOrBelow(ReputationBand.restricted)
                      ? t.bannerRestrictedTitle
                      : t.bannerWarningTitle,
                  style: AppText.bodyStrong.copyWith(color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            t.bannerBody(score: reputation.score),
            style: AppText.caption.copyWith(fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 6),
          Text(
            band.perks(context),
            style: AppText.captionStrong.copyWith(fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 8),
          Text(
            t.bannerHow,
            style: AppText.captionFaint.copyWith(fontSize: 12.5, height: 1.5),
          ),
        ],
      ),
    );
  }
}
