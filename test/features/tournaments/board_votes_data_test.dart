import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/data/api/tournaments_api.dart';
import 'package:playchess2earn/src/features/tournaments/data/mappers/tournaments_mapper.dart';
import 'package:playchess2earn/src/features/tournaments/data/models/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/data/repositories/tournament_votes_repository_impl.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/board_vote.dart';

/// The votes endpoint in miniature: records the request and answers [json].
class _VotesServer implements HttpClientAdapter {
  _VotesServer(this.json);

  final Object json;

  RequestOptions? request;
  String? body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    body = requestStream == null
        ? null
        : utf8.decode(
            await requestStream.fold<List<int>>(
              [],
              (bytes, chunk) => bytes..addAll(chunk),
            ),
          );

    return ResponseBody.fromString(
      jsonEncode(json),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

TournamentVotesRepositoryImpl _repository(_VotesServer server) =>
    TournamentVotesRepositoryImpl(
      api: TournamentsApi(
        Dio()..httpClientAdapter = server,
        baseUrl: 'http://api.test',
      ),
    );

/// "Who wins?" on a live board (EG-870): the wire shapes of the tally, the two
/// endpoints, and the topic the counts arrive on.
void main() {
  group('the tally off the wire', () {
    test('reads the counts and the viewer\'s own pick', () {
      final tally = boardVoteTallyModelToEntity(
        BoardVoteTallyModel.fromJson({
          'gameId': 'abc12345',
          'white': 3,
          'draw': 1,
          'black': 2,
          'mine': 'WHITE',
        }),
      );

      expect(tally.gameId, 'abc12345');
      expect((tally.white, tally.draw, tally.black), (3, 1, 2));
      expect(tally.total, 6);
      expect(tally.mine, BoardVotePick.white);
    });

    test('a null pick is no vote', () {
      final tally = boardVoteTallyModelToEntity(
        BoardVoteTallyModel.fromJson({
          'gameId': 'g',
          'white': 0,
          'draw': 4,
          'black': 0,
          'mine': null,
        }),
      );

      expect(tally.mine, isNull);
      expect(tally.total, 4);
    });

    test('a pick this build does not know is no vote rather than a crash', () {
      final tally = boardVoteTallyModelToEntity(
        BoardVoteTallyModel.fromJson({
          'gameId': 'g',
          'white': 1,
          'draw': 0,
          'black': 0,
          'mine': 'ABSTAIN',
        }),
      );

      expect(tally.mine, isNull);
    });

    test('a frame off the topic carries counts and no pick', () {
      final tally = boardVoteTallyModelToEntity(
        BoardVoteTallyModel.fromJson({
          'gameId': 'g',
          'white': 3,
          'draw': 1,
          'black': 2,
        }),
      );

      expect((tally.white, tally.draw, tally.black), (3, 1, 2));
      expect(tally.mine, isNull);
    });
  });

  group('the endpoints', () {
    test('the tallies are read from the tournament\'s votes', () async {
      final server = _VotesServer([
        {'gameId': 'g1', 'white': 3, 'draw': 1, 'black': 2, 'mine': 'DRAW'},
        {'gameId': 'g2', 'white': 0, 'draw': 0, 'black': 1, 'mine': null},
      ]);

      final tallies = await _repository(server).getVotes('t1');

      expect(server.request?.method, 'GET');
      expect(server.request?.uri.path, '/tournaments/t1/votes');
      expect(tallies.map((it) => it.gameId), ['g1', 'g2']);
      expect(tallies.first.mine, BoardVotePick.draw);
      expect(tallies.last.mine, isNull);
    });

    test('a vote is posted to its board with the pick by name', () async {
      final server = _VotesServer({
        'gameId': 'g1',
        'white': 1,
        'draw': 0,
        'black': 3,
        'mine': 'BLACK',
      });

      final tally = await _repository(
        server,
      ).vote(tournamentId: 't1', gameId: 'g1', pick: .black);

      expect(server.request?.method, 'POST');
      expect(server.request?.uri.path, '/tournaments/t1/boards/g1/vote');
      expect(jsonDecode(server.body!), {'pick': 'BLACK'});
      expect(tally.black, 3);
      expect(tally.mine, BoardVotePick.black);
    });
  });

  test('the counts are followed on the interpolated votes topic', () {
    final container = ProviderContainer(
      overrides: [
        sessionAccessTokenProvider.overrideWithValue(null),
        channeledStompClientProvider().overrideWith((ref) {
          final client = ChanneledStompClient(
            'ws://localhost/test',
            startConnected: false,
          );

          ref.onDispose(client.dispose);

          return client;
        }),
      ],
    );

    addTearDown(container.dispose);

    expect(
      container.read(tournamentVotesRealtimeProvider('t-9')).destination,
      '/topic/tournament/t-9/votes',
    );
  });
}
