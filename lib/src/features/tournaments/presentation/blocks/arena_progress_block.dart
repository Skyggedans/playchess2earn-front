import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// How far through the arena we are, and how far through it you are.
///
/// The design's fixed round timeline does not survive contact with continuous
/// pairing — there are no rounds, and different players have played different
/// numbers of games. So the bar is the tournament's own wall clock, and the
/// nodes under it are the viewer's own games: what actually advances for them.
class ArenaProgressBlock extends HookWidget {
  const ArenaProgressBlock({super.key, required this._tournament});

  final Tournament _tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.arena;

    // The server's stamp is the truth; ticking locally between payloads is only
    // what keeps the second hand moving.
    final elapsed = useState(Duration.zero);

    useEffect(() {
      final ticker = Stream<void>.periodic(const Duration(seconds: 1));
      final subscription = ticker.listen((_) {
        elapsed.value = elapsed.value + const Duration(seconds: 1);
      });

      return subscription.cancel;
    }, [_tournament.serverNow]);

    final now = _tournament.serverNow.add(elapsed.value);
    final total = _tournament.endsAt.difference(_tournament.startsAt);
    final done = now.difference(_tournament.startsAt);

    final progress = total.inSeconds <= 0
        ? 0.0
        : (done.inSeconds / total.inSeconds).clamp(0.0, 1.0);

    final gamesPlayed = _tournament.me?.gamesPlayed ?? 0;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Text(switch (_tournament.status) {
                .scheduled => t.notStarted,
                .running => t.running,
                .finishing => t.finishing,
                .completed || .canceled || .unknown => t.over,
              }, style: AppText.bodyBold),
              const Spacer(),
              if (_tournament.status.isLive)
                Pill(
                  child: Text(
                    formatCountdown(_tournament.endsAt.difference(now)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: AppRadii.brSm,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Palette.navy3,
              valueColor: const AlwaysStoppedAnimation(Palette.yellow),
            ),
          ),
          if (_tournament.isJoined) ...[
            const SizedBox(height: 12),
            Text(
              gamesPlayed == 0
                  ? t.noGamesYet
                  : t.gamesPlayed(count: gamesPlayed),
              style: AppText.captionFaint,
            ),
          ],
        ],
      ),
    );
  }
}
