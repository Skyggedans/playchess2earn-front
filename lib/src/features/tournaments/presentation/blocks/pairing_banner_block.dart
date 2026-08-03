import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// "Stand by — we're pairing you" → "Your game is ready."
///
/// The arena pairs on its own clock, so a player waiting has nothing to do and
/// no way to hurry it. This says so plainly, and the moment a board opens it
/// hands over the only thing worth tapping.
///
/// Listens on the player's own channel rather than the shared scoreboard: which
/// board is yours, and which colour, is nobody else's business.
class PairingBannerBlock extends ConsumerWidget {
  const PairingBannerBlock({
    super.key,
    required this._tournament,
    required this._userId,
  });

  final Tournament _tournament;
  final int _userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.arena;
    final event = ref.watch(tournamentUserEventsProvider(_userId)).value;

    final pairing =
        event?.kind == TournamentUserEventKind.paired &&
            event?.tournamentId == _tournament.id
        ? event
        : null;

    final gameId = pairing?.gameId;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      color: gameId == null ? null : Palette.yellowFill08,
      child: Row(
        children: [
          GlyphBadge(
            icon: gameId == null
                ? Icons.hourglass_top_rounded
                : Icons.sports_esports_rounded,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  gameId == null ? t.standBy : t.boardReady,
                  style: AppText.bodyBold,
                ),
                const SizedBox(height: 3),
                Text(
                  gameId == null
                      ? t.standBySub
                      : t.boardReadySub(board: pairing?.boardNumber ?? 0),
                  style: AppText.captionFaint,
                ),
              ],
            ),
          ),
          if (gameId != null)
            GoldButton(
              onPressed: () => GameRoute(gameId).go(context),
              child: Text(t.openBoard),
            ),
        ],
      ),
    );
  }
}
