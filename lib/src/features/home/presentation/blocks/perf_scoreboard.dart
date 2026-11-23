import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/home/presentation/performance_period_text.dart';
import 'package:playchess2earn/src/features/running_games/integration/providers.dart';
import 'package:playchess2earn/src/features/user/integration/performance.dart';

/// `.perfbar` — the two cards above "Your performance": where the viewer's
/// rating stands, and that the detector is running.
///
/// It sits inside the stats block rather than beside the live feed because that
/// is where the design puts it (`design/home-stats.jsx:97-99`), and because the
/// left card is the same person's data as the block below it.
class PerfScoreboard extends StatelessWidget {
  const PerfScoreboard({super.key, required this._performance});

  final UserPerformance _performance;

  @override
  Widget build(BuildContext context) {
    final rating = _RatingCard(performance: _performance);

    const antiCheat = _AntiCheatCard();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: AdaptiveWindow(
        at: Breakpoints.laptop,
        narrow: (_) => Column(
          crossAxisAlignment: .stretch,
          children: [rating, const SizedBox(height: 14), antiCheat],
        ),
        // `.perfbar` is 1.15fr / 1fr, and falls to one column at ≤980. Grid
        // rows are equal-height, and a bare stretched Row inside a scroll view
        // has no height to stretch to — the same IntrinsicHeight the ui kit's
        // own stretched columns use.
        wide: (_) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              Expanded(flex: 115, child: rating),
              const SizedBox(width: 14),
              const Expanded(flex: 100, child: antiCheat),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerfCard extends StatelessWidget {
  const _PerfCard({required this._child});

  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        border: Border.all(color: Palette.line),
      ),
      child: _child,
    );
  }
}

/// `.pb-card.pb-stats` — the rating, the window's profit, and how far the next
/// rung is.
class _RatingCard extends StatelessWidget {
  const _RatingCard({required this._performance});

  final UserPerformance _performance;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.home.perf;
    final p = _performance;
    final isUp = p.ratingDelta >= 0;

    return _PerfCard(
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(
                child: _Figure(
                  label: l10n.yourRating,
                  value: Row(
                    mainAxisSize: .min,
                    crossAxisAlignment: .baseline,
                    textBaseline: .alphabetic,
                    children: [
                      Text('${p.rating}', style: _bigStyle),
                      const SizedBox(width: 8),
                      Text(
                        '${isUp ? '▲' : '▼'} ${p.ratingDelta.abs()}',
                        style: AppText.captionStrong.copyWith(
                          color: isUp ? Palette.green : Palette.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _Figure(
                  label: l10n.periodProfit(unit: p.period.unit(context)),
                  value: CoinAmount(
                    amount: formatSignedCoinAmount(p.net),
                    size: 16,
                    style: _bigStyle.copyWith(
                      color: p.net >= 0 ? Palette.green : Palette.red,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _TitleProgress(performance: p),
        ],
      ),
    );
  }

  static final _bigStyle = AppText.display.copyWith(
    fontSize: 30,
    height: 1.05,
    color: Palette.ink,
  );
}

class _Figure extends StatelessWidget {
  const _Figure({required this._label, required this._value});

  final String _label;
  final Widget _value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(_label.toUpperCase(), style: AppText.label),
        const SizedBox(height: 6),
        _value,
      ],
    );
  }
}

/// `.pb-prog` — how far across the current rating band the viewer is.
///
/// The band's two ends both come from the server, so the GM/IM/FM/CM ladder
/// exists in exactly one place. At the top of it there is no band left to draw,
/// and the bar goes away rather than sitting full forever.
class _TitleProgress extends StatelessWidget {
  const _TitleProgress({required this._performance});

  final UserPerformance _performance;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.home.perf;
    final p = _performance;
    final title = p.title;

    final current = title == null
        ? l10n.unrated(rating: p.rating)
        : l10n.currentTier(title: title, rating: p.rating);

    final next = p.nextTitle;
    final nextRating = p.nextTitleRating;

    if (next == null || nextRating == null) {
      return _ProgressCaption(left: current, right: l10n.atTheTop);
    }

    final floor = p.titleRating ?? 0;
    final span = nextRating - floor;
    final fraction = span <= 0
        ? 1.0
        : ((p.rating - floor) / span).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(999)),
          child: SizedBox(
            height: 6,
            child: ColoredBox(
              color: Palette.navy3,
              child: FractionallySizedBox(
                alignment: .centerStart,
                widthFactor: fraction,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Palette.yellow, Color(0xFFF0C896)],
                    ),
                  ),
                  child: SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _ProgressCaption(
          left: current,
          right: l10n.toNextTitle(
            points: nextRating - p.rating,
            title: next,
            rating: nextRating,
          ),
          isRightHighlighted: true,
        ),
      ],
    );
  }
}

class _ProgressCaption extends StatelessWidget {
  const _ProgressCaption({
    required this._left,
    required this._right,
    this._isRightHighlighted = false,
  });

  final String _left;
  final String _right;
  final bool _isRightHighlighted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            _left,
            overflow: TextOverflow.ellipsis,
            style: AppText.captionFaint,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            _right,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: AppText.captionFaint.copyWith(
              color: _isRightHighlighted ? Palette.yellow : null,
            ),
          ),
        ),
      ],
    );
  }
}

/// `.pb-card.pb-ac` — that the detector is running, and how much it looked at
/// today.
///
/// The count rides the live pulse, which the block beside this one already
/// subscribes to. There is no "View anti-cheat log" link: the detector's own
/// output is deliberately never public (see `ReputationPill`), so the link in
/// the mockup has nowhere to lead.
class _AntiCheatCard extends ConsumerWidget {
  const _AntiCheatCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.home.perf;
    final verified = ref.watch(watchPulseProvider).value?.verifiedToday;

    return _PerfCard(
      child: Stack(
        children: [
          PositionedDirectional(
            end: -12,
            bottom: -18,
            child: Opacity(
              opacity: .15,
              // `design/homepage.css:540` paints it `var(--gold)`. Green is
              // already the live dot and the "all clear" word in this card's
              // own heading, and a green shield behind them reads as a third
              // status light rather than a watermark.
              child: Icon(
                Icons.shield_outlined,
                size: 96,
                color: Palette.yellow,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Row(
                children: [
                  const PulsingDot(color: Palette.green),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.antiCheatTitle,
                      style: AppText.bodyStrong,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Pill(
                    background: Palette.greenFill16,
                    foreground: Palette.green,
                    child: Text(l10n.antiCheatActive),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _AntiCheatRow(
                icon: Icons.check_circle_outline_rounded,
                // A dash until the frame lands: nobody is served by a card that
                // announces zero games checked as though it were the answer.
                label: l10n.verifiedToday(
                  count: verified == null
                      ? unknownStat
                      : formatCompactCount(verified),
                ),
              ),
              const SizedBox(height: 8),
              _AntiCheatRow(
                icon: Icons.videocam_outlined,
                label: l10n.securedBy,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AntiCheatRow extends StatelessWidget {
  const _AntiCheatRow({required this._icon, required this._label});

  final IconData _icon;
  final String _label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(_icon, size: 14, color: Palette.inkFaint),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _label,
            style: AppText.caption,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
