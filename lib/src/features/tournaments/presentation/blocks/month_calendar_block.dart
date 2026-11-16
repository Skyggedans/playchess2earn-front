import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_schedule_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/speed_glyph.dart';

/// The month as a calendar of counts.
///
/// A month holds thousands of tournaments, so it is deliberately not the same
/// data as the day and week views: it reads the server's per-day aggregate
/// rather than the schedule itself. Tapping a cell drops into that day, which
/// is where the individual events live.
class MonthCalendarBlock extends ConsumerWidget {
  const MonthCalendarBlock({super.key, required this._from, required this._to});

  /// Local midnight on the first of the month.
  final DateTime _from;

  /// Local midnight on the first of the next month.
  final DateTime _to;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calendar = ref.watch(tournamentCalendarProvider(_from, _to));

    return calendar.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 56),
        child: Center(
          child: Text(
            context.t.tournaments.errors.load,
            style: AppText.bodyDim,
          ),
        ),
      ),
      data: (days) => _Grid(from: _from, to: _to, days: days),
    );
  }
}

class _Grid extends ConsumerWidget {
  const _Grid({required this.from, required this.to, required this.days});

  final DateTime from;
  final DateTime to;
  final List<TournamentDay> days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final byDate = {for (final day in days) _key(day.date.toLocal()): day};
    final today = _key(DateTime.now());

    // Mondays first, so the grid starts on the same weekday the week view does.
    final leading = from.weekday - 1;
    final total = to.difference(from).inDays;
    final cells = ((leading + total) / 7).ceil() * 7;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth = constraints.maxWidth / 7;

        // A seventh of a phone is ~55 px: the time-control rows cannot be read
        // in it, so a phone gets the date and a dot with the day's count.
        final isCompact = constraints.maxWidth < Breakpoints.phone;
        final cellHeight = isCompact ? _compactCellHeight : _cellHeight;

        return Column(
          crossAxisAlignment: .stretch,
          children: [
            Row(
              children: _weekdays
                  .map(
                    (label) => SizedBox(
                      width: cellWidth,
                      child: Text(label, style: AppText.captionFaint),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            ...List.generate((cells / 7).ceil(), (week) {
              return Row(
                crossAxisAlignment: .start,
                children: List.generate(7, (weekday) {
                  final index = week * 7 + weekday - leading;

                  if (index < 0 || index >= total) {
                    return SizedBox(width: cellWidth, height: cellHeight);
                  }

                  final date = from.add(Duration(days: index));
                  final day = byDate[_key(date)];
                  final isToday = _key(date) == today;

                  void open() => ref
                      .read(tournamentScheduleControllerProvider.notifier)
                      .openDay(date);

                  return SizedBox(
                    key: ValueKey('month-cell-${_key(date)}'),
                    width: cellWidth,
                    height: cellHeight,
                    child: isCompact
                        ? _CompactCell(
                            date: date,
                            day: day,
                            isToday: isToday,
                            onTap: open,
                          )
                        : _Cell(
                            date: date,
                            day: day,
                            isToday: isToday,
                            onTap: open,
                          ),
                  );
                }),
              );
            }),
          ],
        );
      },
    );
  }

  static String _key(DateTime at) => '${at.year}-${at.month}-${at.day}';

  static const double _cellHeight = 120;

  static const double _compactCellHeight = 56;

  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.date,
    required this.day,
    required this.onTap,
    required this.isToday,
  });

  final DateTime date;
  final TournamentDay? day;
  final VoidCallback onTap;

  /// Today's cell is picked out, as in the mockup — a month grid with nothing
  /// marking the current day makes you count.
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.calendar;
    final total = day?.total ?? 0;

    return Padding(
      padding: const EdgeInsets.all(3),
      child: InkWell(
        onTap: total == 0 ? null : onTap,
        borderRadius: AppRadii.brSm,
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: Palette.navy2,
            borderRadius: AppRadii.brSm,
            border: Border.all(
              color: isToday
                  ? Palette.yellow
                  : (day?.isJoined ?? false)
                  ? Palette.lineStrong
                  : Palette.line,
            ),
          ),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Row(
                children: [
                  Text(
                    '${date.day}',
                    style: isToday
                        ? AppText.captionStrong.copyWith(color: Palette.yellow)
                        : AppText.captionStrong,
                  ),
                  const SizedBox(width: 8),
                  // The count shares the date's line: on a line of its own it
                  // cost the cell the height its last row needed, and the link
                  // at the bottom was drawn across the border.
                  Expanded(
                    child: total == 0
                        ? const SizedBox.shrink()
                        : Text(
                            t.total(count: total),
                            style: AppText.captionFaint,
                            maxLines: 1,
                            overflow: .ellipsis,
                          ),
                  ),
                  if (day?.isJoined ?? false)
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 12,
                      color: Palette.yellow,
                    ),
                  if (day?.isSponsored ?? false)
                    const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Icon(
                        Icons.workspace_premium_rounded,
                        size: 12,
                        color: Palette.yellow,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              if (total == 0)
                Text(t.none, style: AppText.captionFaint)
              else ...[
                ...?day?.bySpeed
                    .take(_visibleBuckets)
                    .map((bucket) => _BucketRow(bucket: bucket)),
                const Spacer(),
                // The whole cell already opens the day; the mockup names the
                // action anyway, because a bare grid of numbers does not say it
                // is clickable.
                Text(
                  t.allPerDay(count: total),
                  style: AppText.captionStrong.copyWith(color: Palette.yellow),
                  maxLines: 1,
                  overflow: .ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// How many `(speed, time control)` rows fit before the cell crowds. The rest
  /// are behind the tap, which is what the day view is for.
  static const int _visibleBuckets = 3;
}

/// A phone's month cell: the date, and a dot with the day's count.
///
/// The dot takes the tone of the day's busiest speed, so a glance down the
/// month still says which days are bullet and which are rapid; the rest is
/// one tap away in the day view.
class _CompactCell extends StatelessWidget {
  const _CompactCell({
    required this.date,
    required this.day,
    required this.onTap,
    required this.isToday,
  });

  final DateTime date;
  final TournamentDay? day;
  final VoidCallback onTap;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final total = day?.total ?? 0;
    final buckets = day?.bySpeed ?? const <TournamentDayBucket>[];

    final tone = buckets.isEmpty
        ? Palette.yellow
        : speedTone(buckets.reduce((a, b) => b.count > a.count ? b : a).speed);

    return Padding(
      padding: const EdgeInsets.all(2),
      child: InkWell(
        onTap: total == 0 ? null : onTap,
        borderRadius: AppRadii.brSm,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          decoration: BoxDecoration(
            color: Palette.navy2,
            borderRadius: AppRadii.brSm,
            border: Border.all(
              color: isToday
                  ? Palette.yellow
                  : (day?.isJoined ?? false)
                  ? Palette.lineStrong
                  : Palette.line,
            ),
          ),
          child: Column(
            mainAxisAlignment: .spaceBetween,
            children: [
              Text(
                '${date.day}',
                style: isToday
                    ? AppText.captionStrong.copyWith(color: Palette.yellow)
                    : AppText.captionStrong,
              ),
              if (total > 0)
                Row(
                  mainAxisAlignment: .center,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: tone, shape: .circle),
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        '$total',
                        style: AppText.badge.copyWith(color: Palette.inkDim),
                        maxLines: 1,
                        overflow: .clip,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BucketRow extends StatelessWidget {
  const _BucketRow({required this.bucket});

  final TournamentDayBucket bucket;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          SpeedGlyph(speed: bucket.speed, size: 11),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              formatTimeControl(bucket.timeBaseMs, bucket.timeIncrementMs),
              // The badge token's own colour is the ink for a gold fill,
              // which is dark on this cell.
              style: AppText.badge.copyWith(color: Palette.inkDim),
              overflow: .ellipsis,
            ),
          ),
          Text(
            '${bucket.count}',
            style: AppText.badge.copyWith(color: Palette.inkFaint),
          ),
        ],
      ),
    );
  }
}
