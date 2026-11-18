import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/lane_packer.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/now_line.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/speed_glyph.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/sponsor_tag.dart';

/// The day as a time axis with lanes of blocks.
///
/// The same rows the list shows, laid out against the clock instead of one
/// after another: what a schedule view is actually for is seeing what clashes,
/// and a list cannot show that. Lanes are packed here rather than sent by the
/// server, because which row a tournament lands in is a fact about the other
/// tournaments on screen.
class DayTimelineBlock extends StatelessWidget {
  const DayTimelineBlock({
    super.key,
    required this._items,
    required this._onOpen,
    required this._serverNow,
  });

  final List<TournamentCard> _items;
  final ValueChanged<TournamentCard> _onOpen;
  final DateTime _serverNow;

  /// Vertical pixels per minute. Tuned so an hourly schedule reads without
  /// scrolling and a marathon is still recognisably longer.
  static const double _pxPerMinute = 1.6;

  static const double _axisWidth = 56;
  static const double _laneWidth = 190;

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();

    final placements = LanePacker.pack(
      _items,
      from: (card) => card.startsAt.toLocal(),
      to: (card) => card.endsAt.toLocal(),
    );

    final lanes = LanePacker.laneCount(placements);
    final origin = _floorToHour(
      placements.map((it) => it.from).reduce((a, b) => a.isBefore(b) ? a : b),
    );
    final last = placements
        .map((it) => it.to)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final span = last.difference(origin).inMinutes + _tailMinutes;
    final height = span * _pxPerMinute;

    return SingleChildScrollView(
      scrollDirection: .horizontal,
      child: SizedBox(
        height: height,
        width: _axisWidth + lanes * _laneWidth,
        child: Stack(
          children: [
            _HourAxis(origin: origin, span: span, pxPerMinute: _pxPerMinute),
            ..._nowLine(origin, height),
            ...placements.map(
              (placement) => Positioned(
                left: _axisWidth + placement.lane * _laneWidth,
                top: placement.from.difference(origin).inMinutes * _pxPerMinute,
                width: _laneWidth - 8,
                height:
                    (placement.to.difference(placement.from).inMinutes *
                            _pxPerMinute)
                        .clamp(_minBlockHeight, double.infinity),
                child: _Block(
                  card: placement.item,
                  onTap: () => _onOpen(placement.item),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The "now" rule, drawn against the server's clock rather than the device's.
  /// Omitted when now falls outside the window on screen, where a line pinned
  /// to an edge would claim something untrue.
  List<Widget> _nowLine(DateTime origin, double height) {
    final offset =
        _serverNow.toLocal().difference(origin).inMinutes * _pxPerMinute;

    if (offset < 0 || offset > height) return const [];

    return [
      Positioned(
        left: _axisWidth - 6,
        right: 0,
        top: offset,
        child: const NowLine(),
      ),
    ];
  }

  static DateTime _floorToHour(DateTime at) =>
      DateTime(at.year, at.month, at.day, at.hour);

  /// Breathing room under the last block so it is not flush with the edge.
  static const int _tailMinutes = 20;

  /// A very short tournament still needs enough height to read its own name.
  static const double _minBlockHeight = 46;
}

class _HourAxis extends StatelessWidget {
  const _HourAxis({
    required this.origin,
    required this.span,
    required this.pxPerMinute,
  });

  final DateTime origin;
  final int span;
  final double pxPerMinute;

  @override
  Widget build(BuildContext context) {
    final hours = (span / 60).ceil() + 1;

    return Stack(
      children: List.generate(hours, (index) {
        final at = origin.add(Duration(hours: index));
        final top = index * 60 * pxPerMinute;

        return Positioned(
          left: 0,
          right: 0,
          top: top,
          child: Row(
            children: [
              SizedBox(
                width: DayTimelineBlock._axisWidth,
                child: Text(formatClock(at), style: AppText.captionFaint),
              ),
              const Expanded(child: Divider(height: 1, color: Palette.line)),
            ],
          ),
        );
      }),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.card, required this.onTap});

  final TournamentCard card;
  final VoidCallback onTap;

  /// The podium is three places; the rest of the table is behind the tap.
  static const int _podium = 3;

  /// How tall a block must be before each optional line is drawn. A short
  /// arena gets its name and time control; the podium and the brand need a
  /// block long enough to hold them, rather than being squeezed into one that
  /// is not.
  static const double _prizesFrom = 80;
  static const double _footerFrom = 104;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments;
    final tone = speedTone(card.speed);
    final places = card.prizes.take(_podium).toList();
    final sponsor = card.sponsorName;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.brSm,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: tone.withValues(alpha: card.hasEnded ? 0.08 : 0.18),
            borderRadius: AppRadii.brSm,
            border: Border(left: BorderSide(color: tone, width: 3)),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final height = constraints.maxHeight + 16;
              final hasPrizes = places.isNotEmpty && height >= _prizesFrom;

              final hasFooter =
                  sponsor != null &&
                  height >= (hasPrizes ? _footerFrom : _prizesFrom);

              // Clipped rather than overflowing: the thresholds above are the
              // design, and this is only the guard for a font wider than ours.
              return UnconstrainedBox(
                constrainedAxis: .horizontal,
                alignment: .topLeft,
                clipBehavior: .hardEdge,
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Row(
                      children: [
                        SpeedGlyph(speed: card.speed, size: 14),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            card.name,
                            style: AppText.captionStrong,
                            overflow: .ellipsis,
                          ),
                        ),
                        if (card.isJoined)
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 13,
                            color: Palette.yellow,
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${formatTimeControl(card.timeBaseMs, card.timeIncrementMs)}'
                      ' · ${t.detail.players(taken: card.playerCount, cap: card.maxPlayers)}',
                      style: AppText.captionFaint,
                      overflow: .ellipsis,
                    ),
                    if (hasPrizes) ...[
                      const SizedBox(height: 5),
                      _Places(places: places),
                    ] else if (card.prizePool > 0) ...[
                      const SizedBox(height: 4),
                      CoinAmount(amount: formatMoney(card.prizePool), size: 11),
                    ],
                    if (hasFooter) ...[
                      const SizedBox(height: 6),
                      _SponsorFooter(
                        name: sponsor,
                        accent: sponsorAccent(card.sponsorAccent),
                        slug: card.sponsorSlug,
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// `tlb-prizes` — what first, second and third take home.
///
/// One line in equal shares rather than a wrap: a wrap that breaks onto a
/// second row costs the block the height its footer needed.
class _Places extends StatelessWidget {
  const _Places({required this.places});

  final List<double> places;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: places.indexed
          .map(
            (entry) => Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: CoinAmount(amount: formatMoney(entry.$2), size: 10),
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      formatPlace(context, entry.$1 + 1),
                      style: AppText.captionFaint,
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

/// `tlb-foot` — the brand that backs the event, and the tag that says so.
class _SponsorFooter extends StatelessWidget {
  const _SponsorFooter({
    required this.name,
    required this.accent,
    required this.slug,
  });

  final String name;
  final Color accent;
  final String? slug;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            name.toUpperCase(),
            style: AppText.captionStrong.copyWith(
              color: accentInkOn(accent, Palette.navy2),
            ),
            maxLines: 1,
            overflow: .ellipsis,
          ),
        ),
        const SizedBox(width: 6),
        SponsorTag(accent: accent, slug: slug, isCounted: true),
      ],
    );
  }
}
