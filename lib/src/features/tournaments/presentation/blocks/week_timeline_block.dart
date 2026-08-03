import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/lane_packer.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/speed_glyph.dart';

/// The week as seven columns against one shared clock.
///
/// Reads across rather than down: what a week view answers is "which evening
/// is busy", and stacking the days side by side is the only way to see that at
/// a glance. Within a day the blocks are packed by the same pure packer the
/// day view uses, so an overlap splits the column instead of hiding a row.
class WeekTimelineBlock extends StatelessWidget {
  const WeekTimelineBlock({
    super.key,
    required this._items,
    required this._from,
    required this._onOpen,
  });

  final List<TournamentCard> _items;

  /// Local midnight on the Monday the window starts.
  final DateTime _from;
  final ValueChanged<TournamentCard> _onOpen;

  static const double _pxPerMinute = 0.8;
  static const double _axisWidth = 48;
  static const double _dayWidth = 132;
  static const int _days = 7;

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();

    final byDay = _byDay();
    final hours = _hourWindow(byDay);
    final span = (hours.$2 - hours.$1) * 60;
    final height = span * _pxPerMinute;

    return SingleChildScrollView(
      scrollDirection: .horizontal,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          _Head(from: _from, byDay: byDay),
          const SizedBox(height: 8),
          SizedBox(
            height: height,
            width: _axisWidth + _days * _dayWidth,
            child: Stack(
              children: [
                _HourAxis(
                  fromHour: hours.$1,
                  toHour: hours.$2,
                  pxPerMinute: _pxPerMinute,
                ),
                ...List.generate(_days, (day) {
                  final dayStart = _from.add(Duration(days: day));

                  return _DayColumn(
                    left: _axisWidth + day * _dayWidth,
                    dayStart: dayStart,
                    fromHour: hours.$1,
                    items: byDay[day] ?? const [],
                    onOpen: _onOpen,
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Buckets by the local day the event starts on. An event that runs past
  /// midnight belongs to the evening it began — that is the night people were
  /// looking for it.
  Map<int, List<TournamentCard>> _byDay() {
    final buckets = <int, List<TournamentCard>>{};

    for (final card in _items) {
      final day = card.startsAt.toLocal().difference(_from).inDays;

      if (day < 0 || day >= _days) continue;

      buckets.putIfAbsent(day, () => <TournamentCard>[]).add(card);
    }

    return buckets;
  }

  /// The hours actually in use, so an evening-only week does not render a
  /// mostly-empty morning. Padded by an hour either side to breathe.
  (int, int) _hourWindow(Map<int, List<TournamentCard>> byDay) {
    final all = byDay.values.expand((it) => it);

    if (all.isEmpty) return (9, 24);

    final earliest = all
        .map((it) => it.startsAt.toLocal().hour)
        .reduce((a, b) => a < b ? a : b);

    final latest = all
        .map((it) => it.endsAt.toLocal().hour + 1)
        .reduce((a, b) => a > b ? a : b);

    return ((earliest - 1).clamp(0, 23), (latest + 1).clamp(1, 24));
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.from, required this.byDay});

  final DateTime from;
  final Map<int, List<TournamentCard>> byDay;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: WeekTimelineBlock._axisWidth),
        ...List.generate(WeekTimelineBlock._days, (day) {
          final at = from.add(Duration(days: day));
          final count = byDay[day]?.length ?? 0;

          return SizedBox(
            width: WeekTimelineBlock._dayWidth,
            child: Row(
              children: [
                Text('${at.day}', style: AppText.bodyBold),
                const SizedBox(width: 6),
                Text(_weekday(at.weekday), style: AppText.captionFaint),
                const Spacer(),
                if (count > 0)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text('$count', style: AppText.captionStrong),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  static String _weekday(int weekday) =>
      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];
}

class _HourAxis extends StatelessWidget {
  const _HourAxis({
    required this.fromHour,
    required this.toHour,
    required this.pxPerMinute,
  });

  final int fromHour;
  final int toHour;
  final double pxPerMinute;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: List.generate(toHour - fromHour + 1, (index) {
        final hour = fromHour + index;

        return Positioned(
          left: 0,
          right: 0,
          top: index * 60 * pxPerMinute,
          child: Row(
            children: [
              SizedBox(
                width: WeekTimelineBlock._axisWidth,
                child: Text(
                  '${hour.toString().padLeft(2, '0')}:00',
                  style: AppText.captionFaint,
                ),
              ),
              const Expanded(child: Divider(height: 1, color: Palette.line)),
            ],
          ),
        );
      }),
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.left,
    required this.dayStart,
    required this.fromHour,
    required this.items,
    required this.onOpen,
  });

  final double left;
  final DateTime dayStart;
  final int fromHour;
  final List<TournamentCard> items;
  final ValueChanged<TournamentCard> onOpen;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final placements = LanePacker.pack(
      items,
      from: (card) => card.startsAt.toLocal(),
      to: (card) => card.endsAt.toLocal(),
    );

    final lanes = LanePacker.laneCount(placements);
    final origin = dayStart.add(Duration(hours: fromHour));
    final width = (WeekTimelineBlock._dayWidth - 6) / lanes;

    return Stack(
      children: placements.map((placement) {
        final top =
            placement.from.difference(origin).inMinutes *
            WeekTimelineBlock._pxPerMinute;

        final height =
            placement.to.difference(placement.from).inMinutes *
            WeekTimelineBlock._pxPerMinute;

        return Positioned(
          left: left + placement.lane * width,
          top: top < 0 ? 0 : top,
          width: width - 3,
          height: height.clamp(_minHeight, double.infinity),
          child: _MiniBlock(
            card: placement.item,
            onTap: () => onOpen(placement.item),
          ),
        );
      }).toList(),
    );
  }

  static const double _minHeight = 30;
}

class _MiniBlock extends StatelessWidget {
  const _MiniBlock({required this.card, required this.onTap});

  final TournamentCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = speedTone(card.speed);

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.brSm,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: tone.withValues(alpha: card.hasEnded ? 0.08 : 0.18),
          borderRadius: AppRadii.brSm,
          border: Border(left: BorderSide(color: tone, width: 2)),
        ),
        child: Column(
          crossAxisAlignment: .start,
          mainAxisSize: .min,
          children: [
            Row(
              children: [
                SpeedGlyph(speed: card.speed, size: 11),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    formatTimeControl(card.timeBaseMs, card.timeIncrementMs),
                    style: AppText.badge,
                    overflow: .ellipsis,
                  ),
                ),
                if (card.isJoined)
                  const Icon(
                    Icons.check_rounded,
                    size: 11,
                    color: Palette.yellow,
                  ),
              ],
            ),
            Text(
              '${card.playerCount}',
              style: AppText.badge.copyWith(color: Palette.inkFaint),
            ),
          ],
        ),
      ),
    );
  }
}
