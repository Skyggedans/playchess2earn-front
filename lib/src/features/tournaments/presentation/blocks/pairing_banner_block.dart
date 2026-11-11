import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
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
///
/// A player the arena paused for not coming to their board (GR-ROUND-12) is
/// told that instead, with the one press that puts them back: "stand by" would
/// have them wait for a pairing that is not coming.
class PairingBannerBlock extends HookConsumerWidget {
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

      if (event?.tournamentId != _tournament.id) return;

      // A scored game may have been a no-show, which pauses the player: the
      // standing frame does not say so, the tournament itself does.
      if (event?.kind == TournamentUserEventKind.rank) {
        ref.invalidate(tournamentProvider(_tournament.id));
      }

      if (event?.kind != TournamentUserEventKind.paired) return;

      ref.invalidate(tournamentBoardsProvider(_tournament.id));
    });

    final board = ref.watch(
      tournamentBoardByUserProvider(_tournament.id),
    )[_userId];
    final gameId = board?.gameId;
    final isResuming = useState(false);

    // Paused, and not at a board: a game already open is still theirs to play.
    final isPaused = gameId == null && _tournament.me?.status == .paused;

    Future<void> resume() async {
      if (isResuming.value) return;

      isResuming.value = true;

      try {
        await ref
            .read(resumeTournamentEntryUseCaseProvider)
            .call(_tournament.id);

        ref.invalidate(tournamentProvider(_tournament.id));
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(t.resumeError)));
        }
      } finally {
        if (context.mounted) isResuming.value = false;
      }
    }

    if (isPaused) {
      return SurfaceCard(
        padding: const EdgeInsets.all(20),
        color: Palette.cautionFill12,
        child: Row(
          children: [
            const GlyphBadge(icon: Icons.pause_circle_outline_rounded),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Text(t.pausedTitle, style: AppText.bodyBold),
                  const SizedBox(height: 3),
                  Text(t.pausedSub, style: AppText.captionFaint),
                ],
              ),
            ),
            const SizedBox(width: 12),
            GoldButton(
              onPressed: isResuming.value ? null : resume,
              child: Text(t.imBack),
            ),
          ],
        ),
      );
    }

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
