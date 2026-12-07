import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/analytics/analytics.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/join_tournament_use_case.dart';

import '../../support/recording_analytics.dart';
import 'tournament_fixtures.dart';

class _Repository implements TournamentsRepository {
  _Repository({this.isRefusing = false});

  final bool isRefusing;

  @override
  Future<Tournament> join({
    required String tournamentId,
    String? inviteToken,
  }) async {
    if (isRefusing) throw StateError('not eligible');

    return tournamentFixture();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Every way into a tournament comes through the join use case, so that is
/// where GA4 hears of a join (EG-871).
void main() {
  test('a join the server accepted is told to GA4', () async {
    final sink = RecordingAnalyticsSink();

    await JoinTournamentUseCase(
      repository: _Repository(),
      analytics: Analytics(sink),
    )(tournamentId: 't1');

    expect(sink.names, ['tournament_join']);
  });

  test('a join the server refused is not', () async {
    final sink = RecordingAnalyticsSink();

    final join = JoinTournamentUseCase(
      repository: _Repository(isRefusing: true),
      analytics: Analytics(sink),
    );

    await expectLater(join(tournamentId: 't1'), throwsStateError);

    expect(sink.events, isEmpty);
  });
}
