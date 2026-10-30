import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/application/ratings_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_stats.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_stats_format.dart';

/// The detailed statistics panel (mockup `PfStatsPanel`), inside the rating card
/// and behind its "All stats" toggle.
///
/// It speaks for whichever category the card's mode tabs have selected — for a
/// mode that covers several clocks, the same representative category the chart
/// line is drawn from — or across all of them when the tab is "All".
///
/// Every figure is served by `/user/{id}/stats`, computed from the games. The
/// four tiles this replaces were the whole panel, and three of them used to
/// print the literal word "null" for a mode nobody had played.
class ProfileStatsPanel extends ConsumerWidget {
  const ProfileStatsPanel({
    super.key,
    required this.userId,
    required this.modeLabel,
    this.variant,
    this.speed,
  });

  final int userId;

  /// What to call the selected mode in the heading — "Overall", "Blitz", …
  final String modeLabel;

  /// The category the panel is narrowed to. Both null means every category.
  final GameVariant? variant;
  final GameSpeedClass? speed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.detailedStats;

    final request = profileStatsProvider(
      userId,
      variant: variant,
      speed: speed,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: const BoxDecoration(
        color: Palette.navy1,
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: ref
          .watch(request)
          .when(
            loading: () => const PfCardSpinner(),
            error: (_, _) =>
                PfError(t.cantLoad, onRetry: () => ref.invalidate(request)),
            data: (stats) => stats.hasGames
                ? _Body(stats: stats, modeLabel: modeLabel)
                : EmptyState(
                    title: t.empty,
                    subtitle: t.emptySub,
                    icon: Icons.query_stats_rounded,
                  ),
          ),
    );
  }
}

/// The panel's body: the head line, then three grids of cards.
///
/// Every grid is stretched. Left on its default a [SteppedColumns] measures
/// each card against its own content, and two cards side by side almost never
/// hold the same number of lines — worst on the rated-games pair, where an
/// empty card is a muted line in 24px of padding and the card beside it is one
/// 13px row, and the shorter of the two stops two fifths of the way down.
class _Body extends StatelessWidget {
  const _Body({required this.stats, required this.modeLabel});

  final ProfileStats stats;
  final String modeLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.detailedStats;
    final games = stats.games;
    final results = stats.results;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _Head(stats: stats, modeLabel: modeLabel),
        const SizedBox(height: 14),
        SteppedColumns(
          columns: 2,
          narrower: {Breakpoints.phone: 1},
          spacing: 14,
          runSpacing: 14,
          isStretched: true,
          children: [
            _Cell(
              tag: t.gamesTag(count: games.total),
              rows: [
                (t.rated, games.rated, null),
                (t.tournament, games.tournament, null),
                (t.casual, games.casual, null),
              ],
              total: games.total,
              footer: (
                t.timePlayed,
                formatPlayedTime(games.timePlayed.inMilliseconds),
              ),
            ),
            _Cell(
              tag: switch (results.averageOpponentRating) {
                final rating? => t.resultsTagWithOpponent(rating: '$rating'),
                null => t.resultsTag,
              },
              rows: [
                (t.victories, results.wins, Palette.green),
                (t.draws, results.draws, Palette.inkDim),
                (t.defeats, results.losses, Palette.red),
                (t.disconnections, results.disconnects, Palette.red),
              ],
              // Disconnections are a subset of defeats, so the bars are drawn
              // against the games played rather than against each other.
              total: games.total,
            ),
          ],
        ),
        const SizedBox(height: 14),
        _Extremes(extremes: stats.extremes),
        if (stats.bestVictories.isNotEmpty ||
            stats.worstDefeats.isNotEmpty) ...[
          const SizedBox(height: 14),
          SteppedColumns(
            columns: 2,
            narrower: {Breakpoints.phone: 1},
            spacing: 14,
            runSpacing: 14,
            isStretched: true,
            children: [
              _NamedGames(
                tag: t.bestVictories,
                color: Palette.green,
                games: stats.bestVictories,
              ),
              _NamedGames(
                tag: t.worstDefeats,
                color: Palette.red,
                games: stats.worstDefeats,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.stats, required this.modeLabel});

  final ProfileStats stats;
  final String modeLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.detailedStats;
    final progression = stats.progressionLast12;

    return Wrap(
      spacing: 16,
      runSpacing: 6,
      crossAxisAlignment: .center,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${t.headRating(mode: modeLabel)} ',
                style: AppText.caption,
              ),
              TextSpan(
                text: _figure(stats.rating),
                style: AppText.bodyBold.copyWith(color: Palette.yellow),
              ),
              if (stats.isProvisional)
                TextSpan(
                  text: ' ${t.provisional}',
                  style: AppText.caption.copyWith(color: Palette.inkFaint),
                ),
            ],
          ),
        ),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '${t.progression} ', style: AppText.caption),
              TextSpan(
                text: progression == null
                    ? unknownStat
                    : '${progression >= 0 ? '↑' : '↓'}${progression.abs()}',
                style: AppText.bodyBold.copyWith(
                  color: switch (progression) {
                    null => Palette.inkDim,
                    final value when value >= 0 => Palette.green,
                    _ => Palette.red,
                  },
                ),
              ),
              TextSpan(text: ' · ${t.deviation} ', style: AppText.caption),
              TextSpan(text: _figure(stats.deviation), style: AppText.bodyBold),
            ],
          ),
        ),
      ],
    );
  }
}

/// One of the two labelled blocks: a tag, some bar rows, and an optional plain
/// footer row that has a value but no share of anything.
class _Cell extends StatelessWidget {
  const _Cell({
    required this.tag,
    required this.rows,
    required this.total,
    this.footer,
  });

  final String tag;
  final List<(String, int, Color?)> rows;
  final int total;
  final (String, String)? footer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(tag, style: AppText.statusLabel.copyWith(fontSize: 11.5)),
          const SizedBox(height: 10),
          for (final row in rows)
            _StatRow(label: row.$1, value: row.$2, total: total, color: row.$3),
          if (footer case final line?) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(child: Text(line.$1, style: AppText.caption)),
                Text(line.$2, style: AppText.bodyStrong),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.value,
    required this.total,
    this.color,
  });

  final String label;
  final int value;
  final int total;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final share = total == 0 ? 0.0 : value / total;
    final bar = color ?? Palette.yellow;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: AppText.caption)),
              Text('$value', style: AppText.bodyStrong),
              const SizedBox(width: 8),
              SizedBox(
                width: 38,
                child: Text(
                  total == 0 ? unknownStat : '${(share * 100).round()}%',
                  textAlign: .right,
                  style: AppText.captionFaint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          _Bar(share: share, color: bar),
        ],
      ),
    );
  }
}

/// The share bar under a row.
///
/// `crossAxisAlignment: .stretch` and a height on the Row, not a bare
/// `ColoredBox` in a Row: an unconstrained coloured box collapses to nothing and
/// the bar silently disappears.
class _Bar extends StatelessWidget {
  const _Bar({required this.share, required this.color});

  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final filled = (share * 1000).round().clamp(0, 1000);

    return SizedBox(
      height: 4,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(3)),
        child: Row(
          crossAxisAlignment: .stretch,
          children: [
            if (filled > 0)
              Expanded(
                flex: filled,
                child: ColoredBox(color: color),
              ),
            if (filled < 1000)
              Expanded(
                flex: 1000 - filled,
                child: const ColoredBox(color: Palette.line),
              ),
          ],
        ),
      ),
    );
  }
}

class _Extremes extends StatelessWidget {
  const _Extremes({required this.extremes});

  final ProfileExtremes extremes;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.detailedStats;

    final tiles = <(String, String, String, Color?)>[
      (
        t.highestRating,
        _figure(extremes.highestRating),
        _date(extremes.highestRatingAt),
        Palette.green,
      ),
      (
        t.lowestRating,
        _figure(extremes.lowestRating),
        _date(extremes.lowestRatingAt),
        Palette.red,
      ),
      (
        t.winStreak,
        t.gamesCount(n: extremes.bestWinStreak, count: extremes.bestWinStreak),
        t.current(value: '${extremes.currentWinStreak}'),
        Palette.green,
      ),
      (
        t.lossStreak,
        t.gamesCount(
          n: extremes.bestLossStreak,
          count: extremes.bestLossStreak,
        ),
        t.current(value: '${extremes.currentLossStreak}'),
        Palette.red,
      ),
      (
        t.gamesInARow,
        '${extremes.bestGamesInARow}',
        t.current(value: '${extremes.currentGamesInARow}'),
        null,
      ),
      (
        t.maxSession,
        _span(extremes.longestSession),
        t.average(value: _span(extremes.averageSession)),
        null,
      ),
    ];

    return SteppedColumns(
      columns: 3,
      narrower: {Breakpoints.phone: 2},
      spacing: 10,
      runSpacing: 10,
      isStretched: true,
      children: [
        for (final tile in tiles)
          _ExtremeTile(
            label: tile.$1,
            value: tile.$2,
            detail: tile.$3,
            color: tile.$4,
          ),
      ],
    );
  }
}

class _ExtremeTile extends StatelessWidget {
  const _ExtremeTile({
    required this.label,
    required this.value,
    required this.detail,
    this.color,
  });

  final String label;
  final String value;
  final String detail;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(label, style: AppText.captionFaint),
          const SizedBox(height: 4),
          Text(value, style: AppText.bodyBold.copyWith(color: color)),
          const SizedBox(height: 2),
          Text(detail, style: AppText.captionFaint),
        ],
      ),
    );
  }
}

class _NamedGames extends StatelessWidget {
  const _NamedGames({
    required this.tag,
    required this.color,
    required this.games,
  });

  final String tag;
  final Color color;
  final List<ProfileStatGame> games;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(
            tag,
            style: AppText.statusLabel.copyWith(fontSize: 11.5, color: color),
          ),
          const SizedBox(height: 10),
          if (games.isEmpty)
            PfMuted(context.t.user.profile.detailedStats.noRatedGames)
          else
            for (final game in games)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        game.opponentNickname ?? unknownStat,
                        overflow: .ellipsis,
                        style: AppText.bodyStrong.copyWith(fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${game.ratingDelta >= 0 ? '+' : '−'}'
                      '${game.ratingDelta.abs()}',
                      style: AppText.bodyBold.copyWith(color: color),
                    ),
                    const SizedBox(width: 10),
                    Text(_date(game.playedAt), style: AppText.captionFaint),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// A figure the panel does not have is a dash, never the word "null" and never
/// a zero — "never rated" and "rated 0" are different claims.
String _figure(int? value) => value == null ? unknownStat : '$value';

String _date(DateTime? at) =>
    at == null ? unknownStat : appDate('MMM d, y').format(at.toLocal());

String _span(Duration? span) =>
    span == null ? unknownStat : formatPlayedTime(span.inMilliseconds);
