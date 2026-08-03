import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/tournament_row.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/tournament_row_detail.dart';

/// The schedule as expandable rows.
///
/// Serves both Day and Week: a week simply groups the same rows under their
/// day. Sponsored events are lifted into their own group at the top, because a
/// guaranteed prize fund is the reason someone opened the lobby.
class ScheduleListBlock extends HookWidget {
  const ScheduleListBlock({
    super.key,
    required this._items,
    required this._onOpen,
    this._isGroupedByDay = false,
  });

  final List<TournamentCard> _items;
  final ValueChanged<TournamentCard> _onOpen;
  final bool _isGroupedByDay;

  @override
  Widget build(BuildContext context) {
    // One row open at a time, keyed by id: two expanded panels turn a schedule
    // into a wall of text.
    final openId = useState<String?>(null);

    void toggle(String id) => openId.value = openId.value == id ? null : id;

    final sponsored = _items.where((it) => it.isSponsored).toList();
    final rest = _items.where((it) => !it.isSponsored).toList();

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
              openId: openId.value,
              onToggle: toggle,
              onOpen: _onOpen,
            ),
          )
        else
          ...rest.map(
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
    final t = context.t.tournaments;

    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      color: Palette.navy2,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
            child: Row(
              children: [
                Pill(child: Text(t.row.sponsored)),
                const SizedBox(width: 10),
                Text(t.prizeModel.fundedNote, style: AppText.caption),
              ],
            ),
          ),
          ...items.map(
            (card) => _ExpandableRow(
              card: card,
              isOpen: openId == card.id,
              onToggle: () => onToggle(card.id),
              onOpen: () => onOpen(card),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayGroup extends StatelessWidget {
  const _DayGroup({
    required this.date,
    required this.items,
    required this.openId,
    required this.onToggle,
    required this.onOpen,
  });

  final DateTime date;
  final List<TournamentCard> items;
  final String? openId;
  final ValueChanged<String> onToggle;
  final ValueChanged<TournamentCard> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
          child: Row(
            children: [
              Text(_label(date), style: AppText.bodyBold),
              const SizedBox(width: 10),
              Pill(child: Text('${items.length}')),
            ],
          ),
        ),
        ...items.map(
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
