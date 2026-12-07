import 'package:flutter_riverpod/misc.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/get_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/join_tournament_use_case.dart';

import '../../support/recording_analytics.dart';
import '../tournaments/tournament_fixtures.dart';

/// The two tournaments calls the featured block makes, and nothing else:
/// reading the arena it features and joining it.
class FakeTournamentsRepository implements TournamentsRepository {
  FakeTournamentsRepository({Tournament? tournament})
    : tournament = tournament ?? tournamentFixture();

  Tournament tournament;

  final List<String> joinCalls = [];

  @override
  Future<Tournament> getTournament(String tournamentId) async => tournament;

  @override
  Future<Tournament> join({
    required String tournamentId,
    String? inviteToken,
  }) async {
    joinCalls.add(tournamentId);
    tournament = tournamentFixture(id: tournamentId, me: meFixture());

    return tournament;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

class _SilentLiveController extends TournamentLiveController {
  @override
  Stream<TournamentLiveStandings> build(String tournamentId) =>
      const Stream.empty();
}

/// Points the tournaments feature at [repository] and keeps its live socket
/// quiet, for every id the page under test might feature.
List<Override> featuredTournamentOverrides(
  FakeTournamentsRepository repository,
  Iterable<String> ids,
) => [
  getTournamentUseCaseProvider.overrideWith(
    (ref) => GetTournamentUseCase(repository: repository),
  ),
  joinTournamentUseCaseProvider.overrideWith(
    (ref) => JoinTournamentUseCase(
      repository: repository,
      analytics: silentAnalytics(),
    ),
  ),
  for (final id in ids)
    tournamentLiveControllerProvider(
      id,
    ).overrideWith(_SilentLiveController.new),
];
