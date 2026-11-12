import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/event_clock.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/speed_glyph.dart';

/// Where to go from a tournament that is over or was cancelled.
///
/// That page was a dead end — a status, a disabled button and an empty table —
/// and with a house arena every hour the next event is never far off. Drawn
/// only once there is one to name: while it loads, and when the schedule is
/// empty, the page is simply the page it was.
class NextEventBlock extends ConsumerWidget {
  const NextEventBlock({super.key, required this._tournamentId});

  final String _tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.next;
    final next = ref.watch(upNextTournamentProvider(_tournamentId)).value;

    if (next == null) return const SizedBox.shrink();

    final title = next.isRunningNow ? t.playingNow : t.upNext;

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 24,
        runSpacing: 14,
        alignment: .spaceBetween,
        crossAxisAlignment: .center,
        children: [
          Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(
                title.toUpperCase(),
                style: AppText.captionStrong.copyWith(
                  color: next.isRunningNow ? Palette.green : Palette.yellow,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: .min,
                children: [
                  SpeedGlyph(speed: next.speed),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      next.name,
                      style: AppText.h2,
                      overflow: .ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${formatTimeControl(next.timeBaseMs, next.timeIncrementMs)} · '
                '${next.speed.label(context)} · '
                '${formatDuration(Duration(minutes: next.durationMins))}',
                style: AppText.captionFaint,
              ),
            ],
          ),
          Row(
            mainAxisSize: .min,
            children: [
              EventClock(card: next),
              const SizedBox(width: 20),
              GoldButton(
                onPressed: () => TournamentRoute(next.id).go(context),
                child: Text(t.open),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
