import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// One period's worth of personal performance figures (`home-stats.jsx` STATS).
typedef _Stats = ({
  String unit,
  double net,
  int netPct,
  int games,
  int w,
  int l,
  int d,
  int ratingD,
  int rating,
  int biggest,
  int betsWon,
  int betsTotal,
  List<(String, double)> chart,
});

const Map<String, _Stats> _statsByPeriod = {
  'Day': (
    unit: 'today',
    net: 18.5,
    netPct: 12,
    games: 6,
    w: 4,
    l: 2,
    d: 0,
    ratingD: 11,
    rating: 1263,
    biggest: 25,
    betsWon: 2,
    betsTotal: 3,
    chart: [
      ('09', 5),
      ('11', -10),
      ('13', 8),
      ('15', 0),
      ('17', 15),
      ('19', 0.5),
    ],
  ),
  'Week': (
    unit: 'this week',
    net: 124.5,
    netPct: 18,
    games: 42,
    w: 26,
    l: 14,
    d: 2,
    ratingD: 38,
    rating: 1263,
    biggest: 50,
    betsWon: 7,
    betsTotal: 9,
    chart: [
      ('Mon', 22),
      ('Tue', -14),
      ('Wed', 30),
      ('Thu', 8),
      ('Fri', -6),
      ('Sat', 48),
      ('Sun', 36),
    ],
  ),
  'Month': (
    unit: 'this month',
    net: 512,
    netPct: 31,
    games: 156,
    w: 88,
    l: 60,
    d: 8,
    ratingD: 74,
    rating: 1263,
    biggest: 100,
    betsWon: 24,
    betsTotal: 33,
    chart: [('W1', 86), ('W2', -32), ('W3', 168), ('W4', 290)],
  ),
};

/// `.stats` — "Your performance" with Day/Week/Month toggle, a hero net-profit
/// card with a bar chart, and four KPI tiles.
class StatsSection extends StatefulWidget {
  const StatsSection({super.key});

  @override
  State<StatsSection> createState() => _StatsSectionState();
}

class _StatsSectionState extends State<StatsSection> {
  String _period = 'Week';

  @override
  Widget build(BuildContext context) {
    final s = _statsByPeriod[_period]!;
    final stacked = MediaQuery.sizeOf(context).width <= 980;

    final hero = _HeroCard(period: _period, stats: s);
    final tiles = _Tiles(stats: s);

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          _Head(period: _period, onPeriod: (p) => setState(() => _period = p)),
          const SizedBox(height: 16),
          if (stacked)
            Column(
              crossAxisAlignment: .stretch,
              children: [hero, const SizedBox(height: 14), tiles],
            )
          else
            Row(
              crossAxisAlignment: .start,
              children: [
                Expanded(flex: 23, child: hero),
                const SizedBox(width: 14),
                Expanded(flex: 20, child: tiles),
              ],
            ),
        ],
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.period, required this.onPeriod});

  final String period;
  final ValueChanged<String> onPeriod;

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
            Text(context.t.home.stats.heading, style: AppText.h3),
            const SizedBox(height: 5),
            Text(
              context.t.home.stats.subtitle,
              style: const TextStyle(fontSize: 14, color: Palette.inkDim),
            ),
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
            children: [
              for (final p in ['Day', 'Week', 'Month'])
                _SegButton(
                  label: p,
                  selected: p == period,
                  onTap: () => onPeriod(p),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SegButton extends StatelessWidget {
  const _SegButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Palette.navy1 : null,
          borderRadius: AppRadii.brSm,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: selected ? Palette.ink : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        border: Border.all(color: Palette.line),
      ),
      child: child,
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.period, required this.stats});

  final String period;
  final _Stats stats;

  @override
  Widget build(BuildContext context) {
    final up = stats.net >= 0;
    final sign = up ? '+' : '−';

    return _StatCard(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            '${context.t.home.stats.netProfit} · ${stats.unit}'.toUpperCase(),
            style: AppText.label,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Coin(size: 20, color: up ? Palette.green : Palette.red),
              const SizedBox(width: 6),
              Text(
                '$sign${stats.net.abs()}',
                style: TextStyle(
                  fontFamily: kDisplayFontFamily,
                  fontSize: 34,
                  height: 1.05,
                  color: up ? Palette.green : Palette.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${stats.netPct >= 0 ? '▲' : '▼'} ${stats.netPct.abs()}% vs '
            'previous ${period.toLowerCase()}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: stats.netPct >= 0 ? Palette.green : Palette.red,
            ),
          ),
          const SizedBox(height: 16),
          _ProfitChart(data: stats.chart),
        ],
      ),
    );
  }
}

class _ProfitChart extends StatelessWidget {
  const _ProfitChart({required this.data});

  final List<(String, double)> data;

  @override
  Widget build(BuildContext context) {
    final max = data.fold<double>(1, (m, e) => e.$2.abs() > m ? e.$2.abs() : m);

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        SizedBox(
          height: 96,
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              for (var i = 0; i < data.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _Bar(value: data[i].$2, max: max),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < data.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Text(
                  data[i].$1,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Palette.inkFaint,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// A single up/down bar growing from a centre axis.
class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.max});

  final double value;
  final double max;

  @override
  Widget build(BuildContext context) {
    final up = value >= 0;
    final frac = (value.abs() / max).clamp(0.0, 1.0);

    final bar = FractionallySizedBox(
      heightFactor: frac == 0 ? 0.03 : frac,
      alignment: up ? Alignment.bottomCenter : Alignment.topCenter,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(5)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: up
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
            child: up ? bar : const SizedBox(),
          ),
        ),
        const SizedBox(height: 1, child: ColoredBox(color: Palette.lineStrong)),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: up ? const SizedBox() : bar,
          ),
        ),
      ],
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles({required this.stats});

  final _Stats stats;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;
    final winRate = (stats.w / stats.games * 100).round();
    final tiles = <Widget>[
      _Tile(
        label: l10n.home.stats.winRate,
        value: Text('$winRate%', style: _valStyle),
        footer: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${stats.w}W',
                style: const TextStyle(color: Palette.green),
              ),
              const TextSpan(text: ' · '),
              TextSpan(
                text: '${stats.l}L',
                style: const TextStyle(color: Palette.red),
              ),
              const TextSpan(text: ' · '),
              TextSpan(text: '${stats.d}D'),
            ],
          ),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Palette.inkDim,
          ),
        ),
      ),
      _Tile(
        label: l10n.home.stats.gamesPlayed,
        value: Text('${stats.games}', style: _valStyle),
        footer: Text(stats.unit, style: _subStyle),
      ),
      _Tile(
        label: l10n.home.stats.rating,
        value: Text('${stats.rating}', style: _valStyle),
        footer: Text(
          '${stats.ratingD >= 0 ? '▲' : '▼'} ${stats.ratingD.abs()} '
          '${stats.unit}',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: stats.ratingD >= 0 ? Palette.green : Palette.red,
          ),
        ),
      ),
      _Tile(
        label: l10n.home.stats.biggestWin,
        value: CoinAmount(
          amount: '${stats.biggest}',
          size: 16,
          style: _valStyle.copyWith(color: Palette.yellow),
        ),
        footer: Text(
          l10n.home.stats.betsWon(won: stats.betsWon, total: stats.betsTotal),
          style: _subStyle,
        ),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth < 320 ? 1 : 2;
        final spacing = 14.0;
        final itemW = (constraints.maxWidth - spacing * (cols - 1)) / cols;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final tile in tiles) SizedBox(width: itemW, child: tile),
          ],
        );
      },
    );
  }

  static const _valStyle = TextStyle(
    fontFamily: kDisplayFontFamily,
    fontSize: 26,
    color: Palette.ink,
  );

  static const _subStyle = TextStyle(fontSize: 12, color: Palette.inkFaint);
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, required this.footer});

  final String label;
  final Widget value;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return _StatCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(label.toUpperCase(), style: AppText.label),
          const SizedBox(height: 4),
          value,
          const SizedBox(height: 7),
          footer,
        ],
      ),
    );
  }
}
