import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/data/mappers/tournaments_mapper.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tournament_live_controller.g.dart';

/// The live scoreboard, folded into whatever the REST snapshot already said.
///
/// The broadcast is deliberately partial — it rides a public topic, so it
/// carries no prize, entry fee or pairing — which is why it is merged rather
/// than swapped in. The same discipline the puzzle session controller uses.
///
/// Frames are dropped when their [TournamentLiveStandings.version] is not
/// newer than what is already on screen: a broadcast that overtakes another on
/// a reconnect would otherwise render a standing that has been undone.
@riverpod
class TournamentLiveController extends _$TournamentLiveController {
  @override
  Stream<TournamentLiveStandings> build(String tournamentId) {
    var latest = 0;

    return ref
        .watch(tournamentRealtimeProvider(tournamentId))
        .watchStandings()
        .map(tournamentStandingsStompToEntity)
        .where((standings) {
          if (standings.version <= latest) return false;

          latest = standings.version;

          return true;
        });
  }
}

/// The signed-in player's own arena channel: paired, moved, paid.
@riverpod
Stream<TournamentUserEvent> tournamentUserEvents(Ref ref, int userId) => ref
    .watch(tournamentUserRealtimeProvider(userId))
    .watchMe()
    .map(tournamentUserStompToEntity);
