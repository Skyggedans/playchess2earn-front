import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// Calls a player to the board the arena has just paired them on (EG-727).
///
/// The arena pairs the moment a game ends and the new game's first-move clock
/// starts at once. The only sign of it used to be a strip on the tournament
/// page, so a player still reading their last result forfeited the next games
/// without ever seeing a board. This sits above every page and listens on the
/// player's own channel, so the call reaches them wherever they are.
///
/// It draws nothing of its own: [child] is the page, and [onPaired] is where
/// the shell navigates. A guest, with a null [userId], is listened for on no
/// channel.
class ArenaBoardCall extends ConsumerWidget {
  const ArenaBoardCall({
    super.key,
    required this._userId,
    required this._onPaired,
    required this._child,
  });

  final int? _userId;
  final ValueChanged<String> _onPaired;
  final Widget _child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = _userId;

    if (userId != null) {
      ref.listen(tournamentUserEventsProvider(userId), (_, next) {
        final event = next.value;
        final gameId = event?.gameId;

        if (event?.kind != TournamentUserEventKind.paired || gameId == null) {
          return;
        }

        _onPaired(gameId);
      });
    }

    return _child;
  }
}
