import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/hub_frame.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/panel_head.dart';

/// Tables actually waiting for a field right now.
///
/// Real open seats read off the matchmaking queue — deliberately not the
/// mockup's `pickBots(6)` with random wait times. A page that takes deposits
/// must not invent activity, so when nothing is open this renders nothing at
/// all rather than filling the space with plausible strangers.
class LiveSeatsBlock extends StatelessWidget {
  const LiveSeatsBlock({
    super.key,
    required this._seats,
    required this._onJoin,
  });

  final List<PuzzleOpenSeat> _seats;
  final ValueChanged<PuzzleOpenSeat> _onJoin;

  @override
  Widget build(BuildContext context) {
    if (_seats.isEmpty) return const SizedBox.shrink();

    final t = context.t.puzzles.live;
    final open = _seats.fold(0, (sum, seat) => sum + seat.openTables);

    return SurfaceCard(
      padding: HubFrame.panelPadding(context),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          PanelHead(
            title: t.title,
            subtitle: t.subtitle(count: open),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final seat in _seats)
                _SeatCard(
                  key: ValueKey('${seat.mode}-${seat.stake}'),
                  seat: seat,
                  onJoin: () => _onJoin(seat),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SeatCard extends StatelessWidget {
  const _SeatCard({super.key, required this.seat, required this.onJoin});

  final PuzzleOpenSeat seat;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles;

    return SizedBox(
      width: 200,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Palette.navy1,
          borderRadius: AppRadii.brMd,
          border: Border.all(color: Palette.line),
        ),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            Text(
              _modeName(context, seat.mode),
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
            const SizedBox(height: 6),
            Text(
              t.live.seats(taken: seat.seatsTaken, seats: seat.seats),
              style: AppText.caption,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text('${t.solve.pot} ', style: AppText.caption),
                CoinAmount(amount: puzzleAmount(seat.pot), size: 13),
              ],
            ),
            const SizedBox(height: 12),
            BlueButton(
              onPressed: onJoin,
              child: Text('${t.live.join} · ${puzzleAmount(seat.stake)}'),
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
