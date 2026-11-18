import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';

/// Waiting for the rest of the field.
///
/// The stake is already escrowed against this session, so leaving is a real
/// cancel that refunds rather than dismissing a dialog — which is why the copy
/// says so and the button is not a bare "×".
class PuzzleMatchingCard extends StatelessWidget {
  const PuzzleMatchingCard({
    super.key,
    required this._session,
    required this._onLeave,
  });

  final PuzzleSession _session;
  final VoidCallback _onLeave;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.solve;
    final taken = _session.players.length;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SurfaceCard(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: .min,
            children: [
              SizedBox(
                width: 42,
                height: 42,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: _session.mode.accent,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _session.seats > 2 ? t.matchingRace : t.matching,
                style: AppText.bodyBold,
                textAlign: .center,
              ),
              const SizedBox(height: 6),
              Text(t.matchingHint, style: AppText.caption, textAlign: .center),
              const SizedBox(height: 16),
              Pill(
                child: Text(t.seatsTaken(taken: taken, seats: _session.seats)),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisSize: .min,
                children: [
                  Text('${t.pot} ', style: AppText.caption),
                  CoinAmount(
                    amount: puzzleAmount(_session.pot),
                    size: 14,
                    color: Palette.yellow,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              GhostButton(
                expand: true,
                onPressed: _onLeave,
                child: Text(t.leaveQueue),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
