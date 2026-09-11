import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/hub_frame.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/panel_head.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// Tables actually waiting for a field right now.
///
/// Real open seats read off the matchmaking queue — deliberately not the
/// mockup's `pickBots(6)` with random wait times. A page that takes deposits
/// must not invent activity, so when nothing is open this renders nothing at
/// all rather than filling the space with plausible strangers.
///
/// Each card is the person at the table and how long they have sat there. The
/// wait is measured against the server's clock, the way [PuzzleClock] measures
/// a deadline: the device's offset from [serverNow] is taken once and every
/// tick is read through it, so a wrong local clock cannot make a table look
/// abandoned or brand new. A ticking clock also means this block rebuilds every
/// second while it is on screen.
class LiveSeatsBlock extends HookWidget {
  const LiveSeatsBlock({
    super.key,
    required this._seats,
    required this._serverNow,
    required this._onJoin,
  });

  final List<PuzzleOpenSeat> _seats;

  /// The server's own now, sent with the seats. Null from a backend that
  /// predates it, in which case the device clock stands in unskewed.
  final DateTime? _serverNow;

  final ValueChanged<PuzzleOpenSeat> _onJoin;

  @override
  Widget build(BuildContext context) {
    final serverNow = _serverNow;

    final skew = useMemoized(
      () => serverNow == null
          ? Duration.zero
          : DateTime.now().difference(serverNow),
      [serverNow],
    );

    final now = useNow().subtract(skew);

    if (_seats.isEmpty) return const SizedBox.shrink();

    final t = context.t.puzzles.live;

    return SurfaceCard(
      padding: HubFrame.panelPadding(context),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          // Every card is one table, so the count is the cards themselves.
          PanelHead(
            title: t.title,
            subtitle: t.subtitle(count: _seats.length),
          ),
          const SizedBox(height: 14),
          // `.live-row` is a scroller, not a wrap: the seats are a rail you
          // push sideways, so a phone keeps them one row deep instead of
          // stacking a card per line and pushing the page down.
          //
          // The cards stretch to the tallest of them (a race carries one line
          // more than a duel) and each pins its Join to the bottom, so the
          // rail's buttons line up. Eight cards at most, so the intrinsic
          // pass is cheap.
          SingleChildScrollView(
            scrollDirection: .horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: .stretch,
                children: [
                  for (final seat in _seats) ...[
                    if (seat != _seats.first) const SizedBox(width: 12),
                    _SeatCard(
                      key: ValueKey(seat.tableId),
                      seat: seat,
                      waited: now.difference(seat.openedAt),
                      onJoin: () => _onJoin(seat),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// How the Join button grades a stake (design `hub.jsx` `joinTier`).
///
/// A UI constant, not a wire fact: the thresholds are the mockup's `<= 5` /
/// `<= 10`, chosen so the three presets a duel opens with land one per rung.
/// The server does not know about tiers and should not — they colour a button,
/// nothing else.
enum _JoinTier {
  low(gradient: joinGreenGradient, foreground: Palette.onJoinGreen),
  mid(gradient: primaryGradient, foreground: Palette.onPrimary),
  high(gradient: betGradient, foreground: Color(0xFFFFFFFF));

  const _JoinTier({required this.gradient, required this.foreground});

  final LinearGradient gradient;
  final Color foreground;

  static _JoinTier of(double stake) => stake <= 5
      ? .low
      : stake <= 10
      ? .mid
      : .high;
}

class _SeatCard extends StatelessWidget {
  const _SeatCard({
    super.key,
    required this.seat,
    required this.waited,
    required this.onJoin,
  });

  final PuzzleOpenSeat seat;

  /// How long the table has been open, already corrected for clock skew. A
  /// negative span — a frame that arrived before the table's own stamp — reads
  /// as zero rather than as a countdown.
  final Duration waited;

  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.live;
    final player = seat.player;
    final tier = _JoinTier.of(seat.stake);
    final muted = AppText.caption.copyWith(fontSize: 12);

    return SizedBox(
      width: 180,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Palette.navy3,
          borderRadius: AppRadii.brLg,
          border: Border.all(color: Palette.line),
        ),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            // `.lc-top`: the arena on the left, the wait on the right.
            Row(
              mainAxisAlignment: .spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    _modeName(context, seat.mode).toUpperCase(),
                    style: AppText.label.copyWith(letterSpacing: .6),
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '⏳ ${fmtWait(waited.inSeconds.clamp(0, 1 << 30))}',
                  style: AppText.statusLabel.copyWith(color: Palette.inkDim),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // `.lc-player`: who is sitting there.
            Row(
              children: [
                UserAvatar(avatarUrl: player.avatarUrl, size: 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    player.nickname,
                    style: AppText.bodyBold,
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // The title is the verified one only; without it the line says
            // what the number beside it is, so `1500` cannot be mistaken for
            // a chess rating.
            Text(
              '${player.title ?? t.rated} · ${player.rating}',
              style: muted,
              maxLines: 1,
              overflow: .ellipsis,
            ),
            const SizedBox(height: 8),
            // `.lc-stake`
            Row(
              mainAxisAlignment: .spaceBetween,
              children: [
                Text(
                  t.stake,
                  style: muted.copyWith(fontWeight: FontWeight.w800),
                ),
                CoinAmount(amount: puzzleAmount(seat.stake), size: 12),
              ],
            ),
            // A duel is one player waiting for one more, which the card
            // already says. A race or a tournament is a field filling up,
            // and how full it is decides whether you join it.
            if (seat.seats > 2) ...[
              const SizedBox(height: 8),
              Text(
                t.seats(taken: seat.seatsTaken, seats: seat.seats),
                style: muted,
              ),
            ],
            const Spacer(),
            const SizedBox(height: 10),
            GradientButton(
              onPressed: onJoin,
              gradient: tier.gradient,
              foreground: tier.foreground,
              // `.lc-join` min-height 44: the one tap target on the card.
              minHeight: 44,
              isExpanded: true,
              child: Text('${t.join} · ${puzzleAmount(seat.stake)}'),
            ),
          ],
        ),
      ),
    );
  }

  String _modeName(BuildContext context, PuzzleMode mode) {
    final t = context.t.puzzles.modes;

    return switch (mode) {
      .free => t.free.name,
      .rush => t.rush.name,
      .duel => t.duel.name,
      .race => t.race.name,
      .tournament => t.tournament.name,
      .unknown => '',
    };
  }
}
