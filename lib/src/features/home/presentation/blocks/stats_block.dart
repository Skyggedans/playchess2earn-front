import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/integration/performance.dart';

/// `.stats` — "Your performance": a Day/Week/Month toggle, a hero net-profit
/// card with a bar chart, and four KPI tiles.
///
/// Every figure here is the signed-in player's own, read from
/// `/user/{id}/performance`. It used to be a const map lifted out of the
/// mockup, which meant the page told a brand-new account it had won ◎124.50
/// this week.
///
/// Nothing renders while the session is unresolved or signed out: this is one
/// person's money, and a placeholder for it would be a claim about somebody.
class StatsBlock extends HookConsumerWidget {
  const StatsBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = useState(PerformancePeriod.week);
    final userId = ref.watch(currentUserProvider).value?.id;

    if (userId == null) {
      return const SizedBox.shrink();
    }

    final performance = ref.watch(
      userPerformanceProvider(userId, period.value),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          _Head(period: period.value, onPeriod: (p) => period.value = p),
          const SizedBox(height: 16),
          switch (performance) {
            AsyncData(:final value) when value.games == 0 => _Empty(
              period: period.value,
            ),
            AsyncData(:final value) => _Body(performance: value),
            AsyncError() => _LoadError(
              onRetry: () =>
                  ref.invalidate(userPerformanceProvider(userId, period.value)),
            ),
            _ => const _Skeleton(),
          },
        ],
      ),
    );
  }
}

/// The two cards, laid out `.stats-kpis`: 1.15fr / 1fr, one column at ≤980.
class _Body extends StatelessWidget {
  const _Body({required this._performance});

  final UserPerformance _performance;

  @override
  Widget build(BuildContext context) {
    final hero = _HeroCard(performance: _performance);
    final tiles = _Tiles(performance: _performance);

    return AdaptiveArea(
      at: Breakpoints.laptop,
      narrow: (_) => Column(
        crossAxisAlignment: .stretch,
        children: [hero, const SizedBox(height: 14), tiles],
      ),
      wide: (_) => Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(flex: 23, child: hero),
          const SizedBox(width: 14),
          Expanded(flex: 20, child: tiles),
        ],
      ),
    );
  }
}

/// The shape of the block, with no numbers in it.
///
/// Deliberately not "0 games, ◎0 net": before the answer arrives the page does
/// not know, and zero is a different statement from silence.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return const _StatCard(
      child: SizedBox(
        height: 168,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this._onRetry});

  final VoidCallback _onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.home.stats;

    return _StatCard(
      child: EmptyState(
        title: l10n.loadError,
        icon: Icons.cloud_off_rounded,
        action: GhostButton(
          onPressed: _onRetry,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Text(l10n.retry),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this._period});

  final PerformancePeriod _period;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.home.stats;

    return _StatCard(
      child: EmptyState(
        title: l10n.emptyTitle(unit: _period.unit(context)),
        subtitle: l10n.emptyHint,
        icon: Icons.insights_outlined,
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this._period, required this._onPeriod});

  final PerformancePeriod _period;
  final ValueChanged<PerformancePeriod> _onPeriod;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 12,
      spacing: 16,
      children: [
        Column(
          mainAxisSize: .min,
          crossAxisAlignment: .start,
          children: [
            Text(
              context.t.home.stats.heading,
              style: AppText.h3.sizedAt(
                context,
                at: Breakpoints.phone,
                narrow: 21,
              ),
            ),
            const SizedBox(height: 5),
            Text(context.t.home.stats.subtitle, style: AppText.bodyDim),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Palette.navy3,
            borderRadius: AppRadii.brMd,
            border: Border.all(color: Palette.line),
          ),
          child: Row(
            mainAxisSize: .min,
            children: PerformancePeriod.values
                .map(
                  (p) => _SegButton(
                    label: p.label(context),
                    isSelected: p == _period,
                    onTap: () => _onPeriod(p),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _SegButton extends StatelessWidget {
  const _SegButton({
    required this._label,
    required this._isSelected,
    required this._onTap,
  });

  final String _label;
  final bool _isSelected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: _isSelected ? Palette.navy1 : null,
          borderRadius: AppRadii.brSm,
        ),
        child: Text(
          _label,
          style: AppText.captionStrong.copyWith(
            color: _isSelected ? Palette.ink : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this._child,
    this._padding = const EdgeInsets.all(18),
  });

  final Widget _child;
  final EdgeInsets _padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: _padding,
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        border: Border.all(color: Palette.line),
      ),
      child: _child,
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this._performance});

  final UserPerformance _performance;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.home.stats;
    final net = _performance.net;
    final isUp = net >= 0;
    final sign = isUp ? '+' : '−';
    final pct = _performance.netPct;

    return _StatCard(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            '${l10n.netProfit} · ${_performance.period.unit(context)}'
                .toUpperCase(),
            style: AppText.label,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Coin(size: 20, color: isUp ? Palette.green : Palette.red),
              const SizedBox(width: 6),
              Text(
                '$sign${_formatMoney(net.abs())}',
                style: AppText.display.copyWith(
                  fontSize: 34,
                  height: 1.05,
                  color: isUp ? Palette.green : Palette.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // A dash, not a 0%: with nothing behind this window there is no
          // comparison to state, and inventing one flatters an empty account.
          if (pct == null)
            Text(
              l10n.noComparison,
              style: AppText.captionMedium.copyWith(fontSize: 12.5),
            )
          else
            Text(
              '${pct >= 0 ? '▲' : '▼'} '
              '${_performance.period.vsPrevious(context, pct.abs())}',
              style: AppText.captionMedium.copyWith(
                fontSize: 12.5,
                color: pct >= 0 ? Palette.green : Palette.red,
              ),
            ),
          const SizedBox(height: 16),
          _ProfitChart(
            buckets: _performance.chart,
            period: _performance.period,
          ),
        ],
      ),
    );
  }
}

class _ProfitChart extends StatelessWidget {
  const _ProfitChart({required this._buckets, required this._period});

  final List<PerformanceBucket> _buckets;
  final PerformancePeriod _period;

  @override
  Widget build(BuildContext context) {
    if (_buckets.isEmpty) {
      return const SizedBox.shrink();
    }

    // Floored at 1 so an all-zero window scales rather than dividing by zero.
    final max = _buckets.fold<double>(
      1,
      (m, bucket) => bucket.net.abs() > m ? bucket.net.abs() : m,
    );

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        SizedBox(
          height: 96,
          child: Row(
            crossAxisAlignment: .stretch,
            children: _buckets.indexed
                .expand(
                  (e) => [
                    if (e.$1 > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _Bar(value: e.$2.net, max: max),
                    ),
                  ],
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: _buckets.indexed
              .expand(
                (e) => [
                  if (e.$1 > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _period.bucketLabel(e.$2.startAt, e.$1),
                      textAlign: TextAlign.center,
                      style: AppText.statusLabel,
                    ),
                  ),
                ],
              )
              .toList(),
        ),
      ],
    );
  }
}

/// A single up/down bar growing from a centre axis.
class _Bar extends StatelessWidget {
  const _Bar({required this._value, required this._max});

  final double _value;
  final double _max;

  @override
  Widget build(BuildContext context) {
    final isUp = _value >= 0;
    final frac = (_value.abs() / _max).clamp(0.0, 1.0);

    final bar = FractionallySizedBox(
      heightFactor: frac == 0 ? 0.03 : frac,
      alignment: isUp ? Alignment.bottomCenter : Alignment.topCenter,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(5)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isUp
                ? [Palette.green, const Color(0x8C38CC5D)]
                : [const Color(0x8CFD6746), Palette.red],
          ),
        ),
      ),
    );

    return Column(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: isUp ? bar : const SizedBox(),
          ),
        ),
        const SizedBox(height: 1, child: ColoredBox(color: Palette.lineStrong)),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: isUp ? const SizedBox() : bar,
          ),
        ),
      ],
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles({required this._performance});

  final UserPerformance _performance;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.home.stats;
    final p = _performance;
    final unit = p.period.unit(context);
    final winRate = p.games == 0 ? 0 : (p.wins / p.games * 100).round();

    final tiles = <Widget>[
      _Tile(
        label: l10n.winRate,
        value: Text('$winRate%', style: _valStyle),
        footer: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${p.wins}W',
                style: const TextStyle(color: Palette.green),
              ),
              const TextSpan(text: ' · '),
              TextSpan(
                text: '${p.losses}L',
                style: const TextStyle(color: Palette.red),
              ),
              const TextSpan(text: ' · '),
              TextSpan(text: '${p.draws}D'),
            ],
          ),
          style: AppText.captionStrong.copyWith(color: Palette.inkDim),
        ),
      ),
      _Tile(
        label: l10n.gamesPlayed,
        value: Text('${p.games}', style: _valStyle),
        footer: Text(unit, style: _subStyle),
      ),
      // The mockup's third tile is the streak; the rating it replaced now lives
      // in the scoreboard above, which is where the design puts it.
      _Tile(
        label: l10n.winStreak,
        value: Text(
          l10n.streakValue(count: p.currentWinStreak),
          style: _valStyle.copyWith(
            color: p.currentWinStreak > 0 ? Palette.green : Palette.ink,
          ),
        ),
        footer: Text(
          l10n.bestStreak(
            unit: unit,
            streak: l10n.streakValue(count: p.bestWinStreak),
          ),
          style: _subStyle,
        ),
      ),
      _Tile(
        label: l10n.biggestWin,
        value: p.biggestWin == null
            // Nothing was won in this window, which is not the same as ◎0.
            ? Text(unknownStat, style: _valStyle)
            : CoinAmount(
                amount: _formatMoney(p.biggestWin!),
                size: 16,
                style: _valStyle.copyWith(color: Palette.yellow),
              ),
        footer: Text(l10n.biggestWinSub, style: _subStyle),
      ),
    ];

    return SteppedColumns(
      columns: 2,
      narrower: {Breakpoints.tinyPhone: 1},
      spacing: 14,
      runSpacing: 14,
      children: tiles,
    );
  }

  static final _valStyle = AppText.display.copyWith(
    fontSize: 26,
    color: Palette.ink,
  );

  static const _subStyle = AppText.captionFaint;
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this._label,
    required this._value,
    required this._footer,
  });

  final String _label;
  final Widget _value;
  final Widget _footer;

  @override
  Widget build(BuildContext context) {
    return _StatCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(_label.toUpperCase(), style: AppText.label),
          const SizedBox(height: 4),
          _value,
          const SizedBox(height: 7),
          _footer,
        ],
      ),
    );
  }
}

/// Whole coins where the amount is whole, two decimals where it is not — the
/// mockup shows `124.50` and `18.5`, never `124.5000000001`.
String _formatMoney(double amount) =>
    amount == amount.roundToDouble() && amount.abs() < 1000
    ? amount.toStringAsFixed(amount.truncateToDouble() == amount ? 0 : 2)
    : amount.toStringAsFixed(2);

/// The words a period wears, and how its chart is labelled.
///
/// An extension rather than fields on the entity: these are presentation, and
/// the server deliberately sends no labels so the buckets can be read in the
/// viewer's own zone.
extension on PerformancePeriod {
  String label(BuildContext context) => switch (this) {
    .day => context.t.home.stats.periodDay,
    .week => context.t.home.stats.periodWeek,
    .month => context.t.home.stats.periodMonth,
  };

  String unit(BuildContext context) => switch (this) {
    .day => context.t.home.stats.unitDay,
    .week => context.t.home.stats.unitWeek,
    .month => context.t.home.stats.unitMonth,
  };

  String vsPrevious(BuildContext context, int pct) => switch (this) {
    .day => context.t.home.stats.vsPreviousDay(pct: pct),
    .week => context.t.home.stats.vsPreviousWeek(pct: pct),
    .month => context.t.home.stats.vsPreviousMonth(pct: pct),
  };

  String bucketLabel(DateTime startAt, int index) => switch (this) {
    .day => DateFormat.j().format(startAt),
    .week => DateFormat.E().format(startAt),
    .month => 'W${index + 1}',
  };
}
