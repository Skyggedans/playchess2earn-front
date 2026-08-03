import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// Where the viewer stands, and what it is currently worth.
///
/// Shown only while the arena is live and the viewer is in it. Before the start
/// there is nothing to stand on; afterwards the standings carry the final word.
class MyPositionBlock extends StatelessWidget {
  const MyPositionBlock({super.key, required this._tournament});

  final Tournament _tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.arena;
    final me = _tournament.me;

    if (me == null) return const SizedBox.shrink();

    final gap = me.pointsToPrizeZone;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(t.myPosition, style: AppText.h3),
          const SizedBox(height: 16),
          Wrap(
            spacing: 40,
            runSpacing: 18,
            children: [
              _Stat(
                label: t.rank,
                value: '#${me.rank ?? me.seed ?? '—'}',
                note: t.outOf(field: _tournament.playerCount),
              ),
              _Stat(label: t.points, value: '${me.points}'),
              if (me.prize > 0)
                _Stat(
                  label: t.onCourseFor,
                  value: formatMoney(me.prize),
                  tone: Palette.yellow,
                )
              else if (gap != null)
                _Stat(
                  label: t.toReachPrizes,
                  value: t.pointsShort(points: gap),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.note, this.tone});

  final String label;
  final String value;
  final String? note;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(label.toUpperCase(), style: AppText.captionFaint),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppText.display.copyWith(
            fontSize: 24,
            color: tone ?? Palette.ink,
          ),
        ),
        if (note != null) ...[
          const SizedBox(height: 3),
          Text(note!, style: AppText.captionFaint),
        ],
      ],
    );
  }
}
