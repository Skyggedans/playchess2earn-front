import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// Where "now" falls among things that are scheduled.
///
/// Drawn against the server's clock, never the device's — a schedule is agreed
/// with the server, and a phone an hour out would put the line in a place
/// nobody else sees it.
class NowLine extends StatelessWidget {
  const NowLine({super.key});

  /// Index in [cards] to draw the line before, or null when it does not belong.
  ///
  /// It belongs only between a row that has started and one that has not: at
  /// the very top of a future day, or under the last row of a past one, the
  /// line would only be marking the edge of the window.
  static int? indexIn(List<TournamentCard> cards) {
    if (cards.isEmpty) return null;

    final now = cards.first.serverNow;
    final index = cards.indexWhere((card) => card.startsAt.isAfter(now));

    return index <= 0 ? null : index;
  }

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          _Dot(),
          Expanded(child: Divider(height: 1, color: Palette.red)),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(color: Palette.red, shape: .circle),
    );
  }
}
