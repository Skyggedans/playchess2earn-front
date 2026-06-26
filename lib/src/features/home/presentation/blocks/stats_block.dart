import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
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
    chart: [('W1', 86), ('W2', -32), ('W3', 168), ('W4', 290)],
  ),
};

/// `.stats` — "Your performance" with Day/Week/Month toggle, a hero net-profit
/// card with a bar chart, and four KPI tiles.
class StatsBlock extends HookWidget {
  const StatsBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final period = useState('Week');
    final s = _statsByPeriod[period.value]!;
    final stacked = MediaQuery.sizeOf(context).width <= 980;

    final hero = _HeroCard(period: period.value, stats: s);
    final tiles = _Tiles(stats: s);

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          _Head(period: period.value, onPeriod: (p) => period.value = p),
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
  const _Head({required this._period, required this._onPeriod});

  final String _period;
  final ValueChanged<String> _onPeriod;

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
            children: ['Day', 'Week', 'Month']
                .map(
                  (p) => _SegButton(
                    label: p,
                    selected: p == _period,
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
    required this._selected,
    required this._onTap,
  });

  final String _label;
  final bool _selected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: _selected ? Palette.navy1 : null,
          borderRadius: AppRadii.brSm,
        ),
        child: Text(
          _label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: _selected ? Palette.ink : Palette.inkDim,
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
  const _HeroCard({required this._period, required this._stats});

  final String _period;
  final _Stats _stats;

  @override
  Widget build(BuildContext context) {
    final up = _stats.net >= 0;
    final sign = up ? '+' : '−';

    return _StatCard(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            '${context.t.home.stats.netProfit} · ${_stats.unit}'.toUpperCase(),
            style: AppText.label,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Coin(size: 20, color: up ? Palette.green : Palette.red),
              const SizedBox(width: 6),
              Text(
                '$sign${_stats.net.abs()}',
                style: TextStyle(
                  fontFamily: displayFontFamily,
                  fontSize: 34,
                  height: 1.05,
                  color: up ? Palette.green : Palette.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${_stats.netPct >= 0 ? '▲' : '▼'} ${_stats.netPct.abs()}% vs '
            'previous ${_period.toLowerCase()}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _stats.netPct >= 0 ? Palette.green : Palette.red,
            ),
          ),
          const SizedBox(height: 16),
          _ProfitChart(data: _stats.chart),
        ],
      ),
    );
  }
}

class _ProfitChart extends StatelessWidget {
  const _ProfitChart({required this._data});

  final List<(String, double)> _data;

  @override
  Widget build(BuildContext context) {
    final max = _data.fold<double>(
      1,
      (m, e) => e.$2.abs() > m ? e.$2.abs() : m,
    );

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        SizedBox(
          height: 96,
          child: Row(
            crossAxisAlignment: .stretch,
            children: _data.indexed
                .expand(
                  (e) => [
                    if (e.$1 > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _Bar(value: e.$2.$2, max: max),
                    ),
                  ],
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: _data.indexed
              .expand(
                (e) => [
                  if (e.$1 > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      e.$2.$1,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Palette.inkFaint,
                      ),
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
    final up = _value >= 0;
    final frac = (_value.abs() / _max).clamp(0.0, 1.0);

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
  const _Tiles({required this._stats});

  final _Stats _stats;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;
    final winRate = (_stats.w / _stats.games * 100).round();

    final tiles = <Widget>[
      _Tile(
        label: l10n.home.stats.winRate,
        value: Text('$winRate%', style: _valStyle),
        footer: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${_stats.w}W',
                style: const TextStyle(color: Palette.green),
              ),
              const TextSpan(text: ' · '),
              TextSpan(
                text: '${_stats.l}L',
                style: const TextStyle(color: Palette.red),
              ),
              const TextSpan(text: ' · '),
              TextSpan(text: '${_stats.d}D'),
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
        value: Text('${_stats.games}', style: _valStyle),
        footer: Text(_stats.unit, style: _subStyle),
      ),
      _Tile(
        label: l10n.home.stats.rating,
        value: Text('${_stats.rating}', style: _valStyle),
        footer: Text(
          '${_stats.ratingD >= 0 ? '▲' : '▼'} ${_stats.ratingD.abs()} '
          '${_stats.unit}',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: _stats.ratingD >= 0 ? Palette.green : Palette.red,
          ),
        ),
      ),
      _Tile(
        label: l10n.home.stats.biggestWin,
        value: CoinAmount(
          amount: '${_stats.biggest}',
          size: 16,
          style: _valStyle.copyWith(color: Palette.yellow),
        ),
        footer: Text(
          l10n.home.stats.gamesWon(won: _stats.w, total: _stats.games),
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
          children: tiles
              .map((tile) => SizedBox(width: itemW, child: tile))
              .toList(),
        );
      },
    );
  }

  static const _valStyle = TextStyle(
    fontFamily: displayFontFamily,
    fontSize: 26,
    color: Palette.ink,
  );

  static const _subStyle = TextStyle(fontSize: 12, color: Palette.inkFaint);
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
