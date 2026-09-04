import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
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

    // The board list is the truth here, not the event. The pairing frame is
    // sent once and never replayed, so a reload on an open game used to put
    // the banner back to "stand by" — and an event alone never retracts, so
    // preferring it would leave the banner pointing at a finished game.
    //
    // The event is still worth listening to as an accelerant: it arrives the
    // moment the board opens, ahead of the list's own refresh.
    ref.listen(tournamentUserEventsProvider(_userId), (_, next) {
      final event = next.value;

      if (event?.kind != TournamentUserEventKind.paired) return;

      if (event?.tournamentId != _tournament.id) return;

      ref.invalidate(tournamentBoardsProvider(_tournament.id));
    });

    final board = ref.watch(
      tournamentBoardByUserProvider(_tournament.id),
    )[_userId];
    final gameId = board?.gameId;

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
                      : t.boardReadySub(board: board?.boardNumber ?? 0),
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
