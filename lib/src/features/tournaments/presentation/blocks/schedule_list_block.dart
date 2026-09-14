import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/now_line.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/tournament_row.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/tournament_row_detail.dart';

/// The schedule as expandable rows.
///
/// Serves both Day and Week: a week simply groups the same rows under their
/// day. Sponsored events are lifted into their own group at the top, because a
/// guaranteed prize fund is the reason someone opened the lobby.
class ScheduleListBlock extends HookConsumerWidget {
  const ScheduleListBlock({
    super.key,
    required this._items,
    required this._onOpen,
    this._isGroupedByDay = false,
    this._from,
    this._to,
  });

  final List<TournamentCard> _items;
  final ValueChanged<TournamentCard> _onOpen;
  final bool _isGroupedByDay;

  /// The window on screen. Only needed when grouping: a day heading claims a
  /// count for the whole day, and the page in hand is not the whole day.
  final DateTime? _from;
  final DateTime? _to;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // One row open at a time, keyed by id: two expanded panels turn a schedule
    // into a wall of text.
    final openId = useState<String?>(null);
    final collapsed = useState(const <DateTime>{});

    void toggle(String id) => openId.value = openId.value == id ? null : id;

    void toggleDay(DateTime day) =>
        collapsed.value = collapsed.value.contains(day)
        ? ({...collapsed.value}..remove(day))
        : {...collapsed.value, day};

    final sponsored = _items.where((it) => it.isSponsored).toList();
    final rest = _items.where((it) => !it.isSponsored).toList();
    final totals = _dayTotals(ref);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (sponsored.isNotEmpty) ...[
          _SponsoredGroup(
            items: sponsored,
            openId: openId.value,
            onToggle: toggle,
            onOpen: _onOpen,
          ),
          const SizedBox(height: 18),
        ],
        if (_isGroupedByDay)
          ..._byDay(rest).entries.map(
            (group) => _DayGroup(
              date: group.key,
              items: group.value,
              total: totals?[_dayKey(group.key)],
              isCollapsed: collapsed.value.contains(group.key),
              onToggleDay: () => toggleDay(group.key),
              openId: openId.value,
              onToggle: toggle,
              onOpen: _onOpen,
            ),
          )
        else
          ..._withNowLine(
            rest,
            (card) => _ExpandableRow(
              card: card,
              isOpen: openId.value == card.id,
              onToggle: () => toggle(card.id),
              onOpen: () => _onOpen(card),
            ),
          ),
      ],
    );
  }

  /// How many tournaments each day really holds, from the calendar aggregate.
  ///
  /// The rows in hand are one page of the window, so counting them would say
  /// "50" for a day with three hundred. Null when the window was not given or
  /// the aggregate has not arrived — the heading then falls back to what it can
  /// honestly count.
  Map<String, int>? _dayTotals(WidgetRef ref) {
    final from = _from;
    final to = _to;

    if (!_isGroupedByDay || from == null || to == null) return null;

    final days = ref.watch(tournamentCalendarProvider(from, to)).value;

    return days == null
        ? null
        : {for (final day in days) _dayKey(day.date.toLocal()): day.total};
  }

  static String _dayKey(DateTime at) => '${at.year}-${at.month}-${at.day}';

  /// The rows, with the "now" rule inserted where it falls.
  static List<Widget> _withNowLine(
    List<TournamentCard> cards,
    Widget Function(TournamentCard) row,
  ) {
    final at = NowLine.indexIn(cards);

    return [
      for (final (index, card) in cards.indexed) ...[
        if (index == at) const NowLine(),
        row(card),
      ],
    ];
  }

  /// Groups by the local calendar day the event starts on, keeping the
  /// schedule's own chronological order inside each group.
  static Map<DateTime, List<TournamentCard>> _byDay(
    List<TournamentCard> items,
  ) {
    final groups = <DateTime, List<TournamentCard>>{};

    for (final card in items) {
      final local = card.startsAt.toLocal();
      final day = DateTime(local.year, local.month, local.day);

      groups.putIfAbsent(day, () => <TournamentCard>[]).add(card);
    }

    return groups;
  }
}

class _ExpandableRow extends StatelessWidget {
  const _ExpandableRow({
    required this.card,
    required this.isOpen,
    required this.onToggle,
    required this.onOpen,
  });

  final TournamentCard card;
  final bool isOpen;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        TournamentRow(card: card, onTap: onToggle, isOpen: isOpen),
        if (isOpen) TournamentRowDetail(card: card, onOpen: onOpen),
      ],
    );
  }
}

/// The sponsored events, under the brands that fund them.
///
/// One band per brand, in the order the schedule first meets them, each over
/// its own rows: the group used to open with a generic line — a badge, the
/// funded note, a link to the sponsors index — which named no one. The band
/// is the brand's own colour and, for a registered brand, its page.
class _SponsoredGroup extends StatelessWidget {
  const _SponsoredGroup({
    required this.items,
    required this.openId,
    required this.onToggle,
    required this.onOpen,
  });

  final List<TournamentCard> items;
  final String? openId;
  final ValueChanged<String> onToggle;
  final ValueChanged<TournamentCard> onOpen;

  @override
  Widget build(BuildContext context) {
    final brands = _byBrand(items).values.toList();

    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      color: Palette.navy2,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final (index, cards) in brands.indexed) ...[
            if (index > 0) const SizedBox(height: 14),
            _LobbyBrandBand(card: cards.first, count: cards.length),
            const SizedBox(height: 6),
            ...cards.map(
              (card) => _ExpandableRow(
                card: card,
                isOpen: openId == card.id,
                onToggle: () => onToggle(card.id),
                onOpen: () => onOpen(card),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Groups by brand — its slug, or its name for a credit-only sponsor that
  /// has no page — keeping the order the schedule first shows each one.
  static Map<String, List<TournamentCard>> _byBrand(
    List<TournamentCard> items,
  ) {
    final groups = <String, List<TournamentCard>>{};

    for (final card in items) {
      groups
          .putIfAbsent(
            card.sponsorSlug ?? card.sponsorName!,
            () => <TournamentCard>[],
          )
          .add(card);
    }

    return groups;
  }
}

/// The brand's band over its rows: the wordmark on the accent, and beside it
/// the one event it funds or how many.
///
/// Wide, the copy stays on the accent, short of the hard stop — a caption
/// running across the edge into the navy would read on neither. On a phone
/// the band goes solid, as the event header does, and the copy takes the
/// whole width.
///
/// The band is one line. A brand's name may run to eighty characters, so the
/// wordmark takes what it needs while it fits and is cut when it does not,
/// and the caption keeps [_captionMinWidth] either way: a band that named the
/// brand and nothing else would not say what it is a band over.
class _LobbyBrandBand extends StatelessWidget {
  const _LobbyBrandBand({required this.card, required this.count});

  /// Any of the brand's cards — they all name the same brand.
  final TournamentCard card;
  final int count;

  static const double _padding = 12;
  static const double _gap = 10;
  static const double _captionMinWidth = 120;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.row;
    final accent = sponsorAccent(card.sponsorAccent);
    final slug = card.sponsorSlug;

    // Only a registered brand has a page. A credit-only sponsor is a name on
    // the band and nothing else, and a band that led nowhere would be worse
    // than one that stays put.
    return InkWell(
      borderRadius: AppRadii.brSm,
      onTap: slug == null ? null : () => SponsorRoute(slug).go(context),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isSplit = constraints.maxWidth > brandBandWrapWidth;
          final inner = constraints.maxWidth - 2 * _padding;
          final copyWidth = isSplit ? inner * brandBandStop : inner;

          return Container(
            padding: const EdgeInsets.symmetric(
              horizontal: _padding,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              gradient: brandBandGradient(
                accent,
                isSplit: isSplit,
                surface: Palette.navy3,
              ),
              borderRadius: AppRadii.brSm,
            ),
            child: Align(
              alignment: .centerLeft,
              child: SizedBox(
                width: copyWidth,
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: math.max(
                          0,
                          copyWidth - _gap - _captionMinWidth,
                        ),
                      ),
                      child: Text(
                        card.sponsorName!.toUpperCase(),
                        style: AppText.brand.copyWith(
                          fontSize: 13,
                          letterSpacing: 1.6,
                          color: onAccentDim(accent),
                        ),
                        maxLines: 1,
                        overflow: .ellipsis,
                      ),
                    ),
                    const SizedBox(width: _gap),
                    Expanded(
                      child: Text(
                        count == 1 ? card.name : t.events(n: count),
                        style: AppText.captionStrong.copyWith(
                          color: onAccent(accent),
                        ),
                        maxLines: 1,
                        overflow: .ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DayGroup extends StatelessWidget {
  const _DayGroup({
    required this.date,
    required this.items,
    required this.total,
    required this.isCollapsed,
    required this.onToggleDay,
    required this.openId,
    required this.onToggle,
    required this.onOpen,
  });

  final DateTime date;
  final List<TournamentCard> items;

  /// Everything that day holds, not just the rows on this page. Null when the
  /// aggregate is not in yet.
  final int? total;
  final bool isCollapsed;
  final VoidCallback onToggleDay;
  final String? openId;
  final ValueChanged<String> onToggle;
  final ValueChanged<TournamentCard> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        InkWell(
          onTap: onToggleDay,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
            child: Row(
              children: [
                AnimatedRotation(
                  turns: isCollapsed ? -.25 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: Palette.inkDim,
                  ),
                ),
                const SizedBox(width: 6),
                Text(_label(date), style: AppText.bodyBold),
                const SizedBox(width: 10),
                Pill(
                  child: Row(
                    mainAxisSize: .min,
                    children: [
                      const Icon(Icons.emoji_events_rounded, size: 12),
                      const SizedBox(width: 4),
                      Text('${total ?? items.length}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isCollapsed)
          ...ScheduleListBlock._withNowLine(
            items,
            (card) => _ExpandableRow(
              card: card,
              isOpen: openId == card.id,
              onToggle: () => onToggle(card.id),
              onOpen: () => onOpen(card),
            ),
          ),
      ],
    );
  }

  static String _label(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
